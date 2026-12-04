// Checker of the APB to Wishbone bridge. Every clock: the Wishbone request follows the APB access phase, PREADY and
// PSLVERR follow ack, err and the timeout rule of docs/spec.md. At the end of every access: the number of clocks, the error
// flag and the read data are compared with the plan of the Wishbone slave (delay, err) and with a memory model that is
// updated only by the APB writes that completed without error.
`uvm_analysis_imp_decl(_plan)

class br_sb extends uvm_scoreboard;

  `uvm_component_utils(br_sb)

  uvm_analysis_imp #(br_cycle, br_sb)  cyc_imp;
  uvm_analysis_imp_plan #(br_tlm, br_sb) plan_imp;

  br_tlm       pq[$];
  br_tlm       cur;
  bit [31:0]   mem[16];
  bit          started;
  int unsigned acc_clk;
  int unsigned n_acc, n_ok, n_bad, n_rd_ok, n_rd_bad, n_pin_err, n_timeout, n_slave_err, n_unmapped;

  // coverage variables
  bit          c_wr;
  bit [2:0]    c_dly;
  bit [1:0]    c_kind, c_strb;

  covergroup cg_acc;
    cp_op:  coverpoint c_wr  { bins rd = {0}; bins wr = {1}; }
    cp_dly: coverpoint c_dly { bins d1 = {0}; bins d2_4 = {1}; bins d5_14 = {2}; bins d15 = {3}; bins timeout = {4}; }
    cx: cross cp_op, cp_dly;
  endgroup

  covergroup cg_err;
    cp_kind: coverpoint c_kind { bins ok = {0}; bins slave_err = {1}; bins unmapped = {2}; bins timeout = {3}; }
    cp_op:   coverpoint c_wr   { bins rd = {0}; bins wr = {1}; }
    cx: cross cp_kind, cp_op;
  endgroup

  covergroup cg_sel;
    cp_s: coverpoint c_strb { bins all = {0}; bins none = {1}; bins partial = {2}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp  = new("cyc_imp", this);
    plan_imp = new("plan_imp", this);
    cg_acc   = new;
    cg_err   = new;
    cg_sel   = new;
  endfunction

  function void write_plan(br_tlm p);
    br_tlm q = br_tlm::type_id::create("q");
    q.op = p.op; q.addr = p.addr; q.data = p.data; q.strb = p.strb; q.delay = p.delay; q.serr = p.serr;
    pq.push_back(q);
  endfunction

  function void pin_err(string msg);
    n_pin_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void write(br_cycle c);
    bit access, to, exp_ready, exp_err, exp_err_end, done;
    int unsigned exp_idx;
    bit [31:0] d, exp_rd;
    bit [7:0]  a;

    if (c.rst) begin
      foreach (mem[i]) mem[i] = 0;
      acc_clk = 0; started = 1; cur = null;
      return;
    end
    if (!started) return;

    access = c.psel && c.penable;

    // Wishbone request
    if (c.wb_cyc !== access || c.wb_stb !== access) pin_err($sformatf("WB request: EXPECTED cyc=stb=%0b ACTUAL cyc=%0b stb=%0b", access, c.wb_cyc, c.wb_stb));
    if (access && (c.wb_adr !== c.paddr || c.wb_dat_o !== c.pwdata || c.wb_sel !== c.pstrb || c.wb_we !== c.pwrite))
      pin_err($sformatf("WB payload: EXPECTED adr=0x%02h dat=0x%08h sel=0x%h we=%0b ACTUAL adr=0x%02h dat=0x%08h sel=0x%h we=%0b",
                        c.paddr, c.pwdata, c.pstrb, c.pwrite, c.wb_adr, c.wb_dat_o, c.wb_sel, c.wb_we));

    if (!access) begin acc_clk = 0; cur = null; end
    else begin
      if (acc_clk == 0) begin
        if (pq.size() == 0) pin_err("APB access without a plan of the Wishbone slave");
        else cur = pq.pop_front();
      end
      to        = (acc_clk == 15) && !c.wb_ack && !c.wb_err;
      exp_ready = c.wb_ack || c.wb_err || to;
      exp_err   = c.wb_err || to;
      if (c.pready !== exp_ready) pin_err($sformatf("PREADY: EXPECTED %0b ACTUAL %0b (access clock %0d, ack=%0b err=%0b)", exp_ready, c.pready, acc_clk, c.wb_ack, c.wb_err));
      if (c.pslverr !== exp_err)  pin_err($sformatf("PSLVERR: EXPECTED %0b ACTUAL %0b (access clock %0d, ack=%0b err=%0b)", exp_err, c.pslverr, acc_clk, c.wb_ack, c.wb_err));

      done = c.pready;
      if (done && cur != null) begin
        a = cur.addr;
        n_acc++;
        exp_err_end = cur.serr || (a >= 8'h40) || (cur.delay >= 16);
        exp_idx     = (cur.delay >= 16) ? 15 : cur.delay;
        if (acc_clk !== exp_idx || c.pslverr !== exp_err_end) begin
          n_bad++;
          `uvm_error(get_name(), $sformatf("ACCESS %s addr=0x%02h: EXPECTED access clock %0d PSLVERR=%0b ACTUAL access clock %0d PSLVERR=%0b MISMATCHED",
                     cur.op == OP_WR ? "write" : "read", a, exp_idx, exp_err_end, acc_clk, c.pslverr))
        end else begin
          n_ok++;
          `uvm_info(get_name(), $sformatf("ACCESS %s addr=0x%02h delay=%0d: EXPECTED access clock %0d PSLVERR=%0b ACTUAL access clock %0d PSLVERR=%0b MATCHED",
                    cur.op == OP_WR ? "write" : "read", a, cur.delay, exp_idx, exp_err_end, acc_clk, c.pslverr), UVM_NONE)
        end
        if (!exp_err_end) begin
          if (cur.op == OP_RD) begin
            exp_rd = mem[a[5:2]];
            if (c.prdata === exp_rd) begin
              n_rd_ok++;
              `uvm_info(get_name(), $sformatf("READ  addr=0x%02h: EXPECTED=0x%08h ACTUAL=0x%08h MATCHED", a, exp_rd, c.prdata), UVM_NONE)
            end else begin
              n_rd_bad++;
              `uvm_error(get_name(), $sformatf("READ  addr=0x%02h: EXPECTED=0x%08h ACTUAL=0x%08h MISMATCHED", a, exp_rd, c.prdata))
            end
          end else begin
            d = mem[a[5:2]];
            for (int i = 0; i < 4; i++) if (c.pstrb[i]) d[8*i +: 8] = c.pwdata[8*i +: 8];
            mem[a[5:2]] = d;
          end
        end
        // coverage
        c_wr  = (cur.op == OP_WR);
        c_dly = (cur.delay >= 16) ? 3'd4 : (cur.delay == 15) ? 3'd3 : (cur.delay >= 5) ? 3'd2 : (cur.delay >= 2) ? 3'd1 : 3'd0;
        cg_acc.sample();
        c_kind = (cur.delay >= 16) ? 2'd3 : cur.serr ? 2'd1 : (a >= 8'h40) ? 2'd2 : 2'd0;
        if (c_kind == 3) n_timeout++; else if (c_kind == 1) n_slave_err++; else if (c_kind == 2) n_unmapped++;
        cg_err.sample();
        if (c_wr) begin c_strb = (c.pstrb == 4'hF) ? 2'd0 : (c.pstrb == 0) ? 2'd1 : 2'd2; cg_sel.sample(); end
      end
      acc_clk++;
    end
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: accesses=%0d access_ok=%0d access_bad=%0d reads_ok=%0d reads_bad=%0d pin_errors=%0d timeouts=%0d slave_errors=%0d unmapped=%0d cg_acc=%0.1f%% cg_err=%0.1f%% cg_sel=%0.1f%%",
              n_acc, n_ok, n_bad, n_rd_ok, n_rd_bad, n_pin_err, n_timeout, n_slave_err, n_unmapped,
              cg_acc.get_inst_coverage(), cg_err.get_inst_coverage(), cg_sel.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
