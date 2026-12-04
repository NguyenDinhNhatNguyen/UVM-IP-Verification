// Checker of the AXI4-Lite register file. Handshakes are collected from the sampled signals. A write is a pair of an
// AW and a W handshake, the register model is updated when the B handshake happens (the master of the tests never
// reads a register that a write in flight is changing). Read data, read and write responses are compared with the model,
// and the latency of the responses is bounded.
class ax_sb extends uvm_scoreboard;

  `uvm_component_utils(ax_sb)

  localparam int unsigned MAX_B_LAT = 4;   // clocks from the last of the AW and W handshakes to bvalid
  localparam int unsigned MAX_R_LAT = 3;   // clocks from the AR handshake to rvalid
  localparam bit [31:0]   ID = 32'h1234_5678;

  uvm_analysis_imp #(ax_cycle, ax_sb) cyc_imp;

  typedef struct { bit [7:0] addr; bit [31:0] data; bit [3:0] strb; int unsigned t; } wr_t;
  typedef struct { bit [7:0] addr; int unsigned t; } rd_t;

  bit [31:0]   m_reg[3];
  bit [7:0]    aw_q[$];
  bit [35:0]   w_q[$];
  wr_t         wq[$];
  rd_t         rq[$];
  bit          started, p_bvalid, p_rvalid;
  int unsigned n_clk, t_aw, t_w, n_awh, n_wh, n_bh;
  int unsigned n_wr, n_rd, n_wr_ok, n_wr_bad, n_rd_ok, n_rd_bad, n_lat_bad, n_extra, n_par;
  int unsigned b_wait, r_wait;

  // coverage variables
  bit [2:0]    c_addr, c_raddr;
  bit [1:0]    c_strb, c_ord;
  bit          c_bwait, c_rwait, c_par;

  function bit [2:0] acls(bit [7:0] a);
    return (a[7:4] != 0) ? 3'd4 : (a[3:2] == 0) ? 3'd0 : (a[3:2] == 1) ? 3'd1 : (a[3:2] == 2) ? 3'd2 : 3'd3;
  endfunction

  covergroup cg_wr;
    cp_addr: coverpoint c_addr { bins reg0 = {0}; bins reg1 = {1}; bins reg2 = {2}; bins ro = {3}; bins unmapped = {4}; }
    cp_strb: coverpoint c_strb { bins none = {0}; bins all = {1}; bins one_lane = {2}; bins two_or_three = {3}; }
    cx: cross cp_addr, cp_strb;
  endgroup

  covergroup cg_order;
    cp_ord:   coverpoint c_ord   { bins aw_first = {0}; bins w_first = {1}; bins same_clock = {2}; }
    cp_bwait: coverpoint c_bwait { bins bready_early = {0}; bins bready_late = {1}; }
    cx: cross cp_ord, cp_bwait;
  endgroup

  covergroup cg_rd;
    cp_addr:  coverpoint c_raddr { bins reg0 = {0}; bins reg1 = {1}; bins reg2 = {2}; bins ro = {3}; bins unmapped = {4}; }
    cp_rwait: coverpoint c_rwait { bins rready_early = {0}; bins rready_late = {1}; }
    cx: cross cp_addr, cp_rwait;
  endgroup

  covergroup cg_par;
    cp_par: coverpoint c_par { bins read_during_write = {1}; bins read_alone = {0}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp  = new("cyc_imp", this);
    cg_wr    = new;
    cg_order = new;
    cg_rd    = new;
    cg_par   = new;
  endfunction

  function bit [31:0] merge(bit [31:0] old, bit [31:0] d, bit [3:0] s);
    bit [31:0] r = old;
    for (int i = 0; i < 4; i++) if (s[i]) r[8*i +: 8] = d[8*i +: 8];
    return r;
  endfunction

  function void write(ax_cycle c);
    bit aw_hs, w_hs, b_hs, ar_hs, r_hs;
    wr_t w;
    rd_t r;
    bit [1:0]  exp_resp;
    bit [31:0] exp_data;

    if (c.rst) begin
      foreach (m_reg[i]) m_reg[i] = 0;
      aw_q.delete(); w_q.delete(); wq.delete(); rq.delete();
      p_bvalid = 0; p_rvalid = 0; started = 1; n_awh = 0; n_wh = 0; n_bh = 0;
      return;
    end
    if (!started) return;
    n_clk++;

    aw_hs = c.awvalid && c.awready;
    w_hs  = c.wvalid  && c.wready;
    b_hs  = c.bvalid  && c.bready;
    ar_hs = c.arvalid && c.arready;
    r_hs  = c.rvalid  && c.rready;

    // ---- write address and data handshakes, a pair makes a write
    if (aw_hs) begin aw_q.push_back(c.awaddr); n_awh++; t_aw = n_clk; end
    if (w_hs)  begin w_q.push_back({c.wstrb, c.wdata}); n_wh++; t_w = n_clk; end
    if ((aw_hs || w_hs) && aw_q.size() > 0 && w_q.size() > 0) begin
      w.addr = aw_q.pop_front();
      begin bit [35:0] x = w_q.pop_front(); w.strb = x[35:32]; w.data = x[31:0]; end
      w.t = n_clk;
      wq.push_back(w);
      c_addr = acls(w.addr);
      c_strb = (w.strb == 0) ? 2'd0 : (w.strb == 4'hF) ? 2'd1 : ($countones(w.strb) == 1) ? 2'd2 : 2'd3;
      cg_wr.sample();
      c_ord = (t_aw == t_w) ? 2'd2 : (t_aw < t_w) ? 2'd0 : 2'd1;
      n_wr++;
    end

    // ---- write response
    if (c.bvalid && !p_bvalid) begin
      b_wait = 0;
      if (wq.size() == 0) begin
        n_extra++;
        `uvm_error(get_name(), $sformatf("WRITE RESPONSE: bvalid with no complete write (AW and W) before it  MISMATCHED"))
      end else begin
        w = wq[0];
        exp_resp = (w.addr[7:4] == 0 && w.addr[3:2] != 3) ? 2'b00 : 2'b10;
        if (c.bresp === exp_resp) begin
          n_wr_ok++;
          `uvm_info(get_name(), $sformatf("WRITE addr=0x%02h data=0x%08h strb=0x%h: EXPECTED bresp=%0d ACTUAL bresp=%0d MATCHED, bvalid %0d clocks after the last of AW and W", w.addr, w.data, w.strb, exp_resp, c.bresp, n_clk - w.t), UVM_NONE)
        end else begin
          n_wr_bad++;
          `uvm_error(get_name(), $sformatf("WRITE addr=0x%02h data=0x%08h strb=0x%h: EXPECTED bresp=%0d ACTUAL bresp=%0d MISMATCHED", w.addr, w.data, w.strb, exp_resp, c.bresp))
        end
        if (n_clk - w.t > MAX_B_LAT) begin
          n_lat_bad++;
          `uvm_error(get_name(), $sformatf("WRITE addr=0x%02h: bvalid came %0d clocks after the last of AW and W, limit %0d  MISMATCHED", w.addr, n_clk - w.t, MAX_B_LAT))
        end
      end
    end
    if (c.bvalid) begin if (!c.bready) b_wait++; end
    if (b_hs) begin
      c_bwait = (b_wait > 0); cg_order.sample();
      if (wq.size() > 0) begin
        w = wq.pop_front();
        if (w.addr[7:4] == 0 && w.addr[3:2] != 3) m_reg[w.addr[3:2]] = merge(m_reg[w.addr[3:2]], w.data, w.strb);
      end
      n_bh++;
    end
    p_bvalid = c.bvalid && !b_hs;

    // ---- read address and data
    if (ar_hs) begin
      r.addr = c.araddr; r.t = n_clk; rq.push_back(r);
      n_rd++;
      c_par = (n_awh > n_bh) || (n_wh > n_bh); if (c_par) n_par++;
      cg_par.sample();
    end
    if (c.rvalid && !p_rvalid) begin
      r_wait = 0;
      if (rq.size() == 0) begin
        n_extra++;
        `uvm_error(get_name(), "READ RESPONSE: rvalid with no read address before it  MISMATCHED")
      end else begin
        r = rq[0];
        if (r.addr[7:4] == 0) begin exp_resp = 2'b00; exp_data = (r.addr[3:2] == 3) ? ID : m_reg[r.addr[3:2]]; end
        else                  begin exp_resp = 2'b10; exp_data = 32'h0; end
        if (c.rdata === exp_data && c.rresp === exp_resp) begin
          n_rd_ok++;
          `uvm_info(get_name(), $sformatf("READ  addr=0x%02h: EXPECTED rdata=0x%08h rresp=%0d ACTUAL rdata=0x%08h rresp=%0d MATCHED, rvalid %0d clocks after the address", r.addr, exp_data, exp_resp, c.rdata, c.rresp, n_clk - r.t), UVM_NONE)
        end else begin
          n_rd_bad++;
          `uvm_error(get_name(), $sformatf("READ  addr=0x%02h: EXPECTED rdata=0x%08h rresp=%0d ACTUAL rdata=0x%08h rresp=%0d MISMATCHED", r.addr, exp_data, exp_resp, c.rdata, c.rresp))
        end
        if (n_clk - r.t > MAX_R_LAT) begin
          n_lat_bad++;
          `uvm_error(get_name(), $sformatf("READ  addr=0x%02h: rvalid came %0d clocks after the address, limit %0d  MISMATCHED", r.addr, n_clk - r.t, MAX_R_LAT))
        end
      end
    end
    if (c.rvalid) begin if (!c.rready) r_wait++; end
    if (r_hs) begin
      if (rq.size() > 0) begin
        r = rq.pop_front();
        c_raddr = acls(r.addr); c_rwait = (r_wait > 0); cg_rd.sample();
      end
    end
    p_rvalid = c.rvalid && !r_hs;
  endfunction

  function void report_phase(uvm_phase phase);
    if (wq.size() > 0 || rq.size() > 0) `uvm_error(get_name(), $sformatf("%0d writes and %0d reads without a response at the end", wq.size(), rq.size()))
    `uvm_info(get_name(), $sformatf("summary: writes=%0d write_resp_ok=%0d write_resp_bad=%0d reads=%0d read_ok=%0d read_bad=%0d late_responses=%0d responses_without_request=%0d reads_during_write=%0d cg_wr=%0.1f%% cg_order=%0.1f%% cg_rd=%0.1f%% cg_par=%0.1f%%",
              n_wr, n_wr_ok, n_wr_bad, n_rd, n_rd_ok, n_rd_bad, n_lat_bad, n_extra, n_par,
              cg_wr.get_inst_coverage(), cg_order.get_inst_coverage(), cg_rd.get_inst_coverage(), cg_par.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
