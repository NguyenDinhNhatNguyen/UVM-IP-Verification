// Model of the bridge, one step per clock (state before the clock edge), written from the rules of docs/spec.md, and a
// model of the APB slave memory for the end to end data check.
class ha_sb extends uvm_scoreboard;

  `uvm_component_utils(ha_sb)

  uvm_analysis_imp #(ha_cycle, ha_sb) cyc_imp;

  typedef enum {M_IDLE, M_SETUP, M_ACCESS, M_ERR1, M_ERR2} m_state_e;
  m_state_e    m_st;
  bit [7:0]    m_addr;
  bit          m_wr, m_hready, m_hresp, m_chk_rd, m_just_done;
  bit [31:0]   m_wdata, m_rdata;
  bit [31:0]   mem [16];
  int unsigned m_acc_n;
  bit          started;
  int unsigned n_clk, n_xfer, n_wr, n_rd, n_err, n_b2b, n_pin_err, n_rd_ok, n_rd_bad, n_ignored;

  // coverage variables
  bit          c_wr, c_errk, c_b2b;
  int unsigned c_dly;           // 0: 1 access clock, 1: 2, 2: 3 or 4, 3: 5 or more
  int unsigned c_kind;          // 0 idle, 1 busy, 2 nonseq selected, 3 seq selected, 4 nonseq not selected

  covergroup cg_xfer;
    cp_op:  coverpoint c_wr  { bins rd = {0}; bins wr = {1}; }
    cp_dly: coverpoint c_dly { bins a1 = {0}; bins a2 = {1}; bins a3_4 = {2}; bins a5_up = {3}; }
    cx: cross cp_op, cp_dly;
  endgroup

  covergroup cg_err;
    cp_res: coverpoint c_errk { bins okay = {0}; bins error = {1}; }
    cp_op:  coverpoint c_wr   { bins rd = {0}; bins wr = {1}; }
    cx: cross cp_res, cp_op;
  endgroup

  covergroup cg_ahb;
    cp_kind: coverpoint c_kind { bins idle = {0}; bins busy = {1}; bins nonseq_sel = {2}; bins seq_sel = {3}; bins nonseq_nosel = {4}; }
    cp_b2b:  coverpoint c_b2b  { bins after_gap = {0}; bins back_to_back = {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_xfer = new;
    cg_err  = new;
    cg_ahb  = new;
  endfunction

  function void pin_err(string msg);
    n_pin_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void reset_model();
    m_st = M_IDLE; m_addr = 0; m_wr = 0; m_hready = 1; m_hresp = 0; m_chk_rd = 0; m_just_done = 0;
    m_wdata = 0; m_rdata = 0; m_acc_n = 0;
    foreach (mem[i]) mem[i] = 0;
  endfunction

  function void write(ha_cycle c);
    bit        exp_psel, exp_pen, accept;
    bit [31:0] exp_pw;

    if (c.rst) begin
      reset_model();
      started = 1;
      return;
    end
    if (!started) return;
    n_clk++;

    // ---- expected outputs from the state before this edge
    exp_psel = (m_st == M_SETUP) || (m_st == M_ACCESS);
    exp_pen  = (m_st == M_ACCESS);
    if (c.hready !== m_hready) pin_err($sformatf("CLOCK #%0d HREADYOUT: EXPECTED %0b ACTUAL %0b (state %s)", n_clk, m_hready, c.hready, m_st.name()));
    if (c.hresp !== m_hresp)   pin_err($sformatf("CLOCK #%0d HRESP: EXPECTED %0b ACTUAL %0b (state %s)", n_clk, m_hresp, c.hresp, m_st.name()));
    if (c.psel !== exp_psel)   pin_err($sformatf("CLOCK #%0d PSEL: EXPECTED %0b ACTUAL %0b (state %s)", n_clk, exp_psel, c.psel, m_st.name()));
    if (c.penable !== exp_pen) pin_err($sformatf("CLOCK #%0d PENABLE: EXPECTED %0b ACTUAL %0b (state %s)", n_clk, exp_pen, c.penable, m_st.name()));
    if (exp_psel) begin
      if (c.paddr !== m_addr) pin_err($sformatf("CLOCK #%0d PADDR: EXPECTED 0x%02h ACTUAL 0x%02h", n_clk, m_addr, c.paddr));
      if (c.pwrite !== m_wr)  pin_err($sformatf("CLOCK #%0d PWRITE: EXPECTED %0b ACTUAL %0b", n_clk, m_wr, c.pwrite));
      exp_pw = (m_st == M_SETUP) ? c.hwdata : m_wdata;
      if (m_wr && c.pwdata !== exp_pw)
        pin_err($sformatf("CLOCK #%0d PWDATA: EXPECTED 0x%08h ACTUAL 0x%08h (state %s)", n_clk, exp_pw, c.pwdata, m_st.name()));
    end
    if (m_chk_rd) begin
      if (c.hrdata === m_rdata) begin
        n_rd_ok++;
        `uvm_info(get_name(), $sformatf("READ  addr=0x%02h: EXPECTED HRDATA=0x%08h ACTUAL HRDATA=0x%08h MATCHED", m_addr, m_rdata, c.hrdata), UVM_NONE)
      end else begin
        n_rd_bad++;
        `uvm_error(get_name(), $sformatf("READ  addr=0x%02h: EXPECTED HRDATA=0x%08h ACTUAL HRDATA=0x%08h MISMATCHED", m_addr, m_rdata, c.hrdata))
      end
    end

    // ---- coverage of the address phase
    accept = (m_st == M_IDLE) && c.hsel && c.htrans[1] && c.hready;
    if (m_st == M_IDLE) begin
      c_kind = (!c.hsel && c.htrans[1]) ? 4 : (c.htrans == 2'b00) ? 0 : (c.htrans == 2'b01) ? 1 : (c.htrans == 2'b10) ? 2 : 3;
      if (!c.hsel && c.htrans[1]) n_ignored++;
      c_b2b  = m_just_done;
      cg_ahb.sample();
    end

    // ---- model update
    m_chk_rd    = 0;
    m_just_done = 0;
    case (m_st)
      M_IDLE: if (accept) begin
        m_addr = c.haddr; m_wr = c.hwrite; m_hready = 0; m_st = M_SETUP; m_acc_n = 0;
        if (c_b2b) n_b2b++;
      end
      M_SETUP: begin
        m_wdata = c.hwdata;
        m_st = M_ACCESS;
      end
      M_ACCESS: begin
        m_acc_n++;
        if (c.pready) begin
          m_rdata = c.prdata;
          n_xfer++;
          if (m_wr) n_wr++; else n_rd++;
          c_wr   = m_wr;
          c_errk = c.pslverr;
          c_dly  = (m_acc_n == 1) ? 0 : (m_acc_n == 2) ? 1 : (m_acc_n <= 4) ? 2 : 3;
          cg_xfer.sample();
          cg_err.sample();
          if (c.pslverr) begin
            n_err++;
            m_hresp = 1; m_st = M_ERR1;
          end else begin
            m_hready = 1; m_st = M_IDLE; m_just_done = 1;
            if (m_wr) begin
              if (m_addr < 8'h40) mem[m_addr[5:2]] = m_wdata;
            end else begin
              m_chk_rd = 1;
              // end to end: an OK read returns the word last written (0 after the reset)
              if (m_addr < 8'h40 && c.prdata !== mem[m_addr[5:2]])
                `uvm_error(get_name(), $sformatf("READ  addr=0x%02h: end to end EXPECTED=0x%08h ACTUAL PRDATA=0x%08h MISMATCHED", m_addr, mem[m_addr[5:2]], c.prdata))
            end
          end
          `uvm_info(get_name(), $sformatf("XFER #%0d %s addr=0x%02h access_clocks=%0d %s", n_xfer, m_wr ? "WRITE" : "READ ", m_addr, m_acc_n, c.pslverr ? "ERROR" : "OKAY"), UVM_NONE)
        end
      end
      M_ERR1: begin m_hready = 1; m_st = M_ERR2; end
      M_ERR2: begin m_hresp = 0;  m_st = M_IDLE; end
    endcase
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: clocks=%0d transfers=%0d writes=%0d reads=%0d errors=%0d back_to_back=%0d ignored_not_selected=%0d reads_ok=%0d reads_bad=%0d pin_errors=%0d cg_xfer=%0.1f%% cg_err=%0.1f%% cg_ahb=%0.1f%%",
              n_clk, n_xfer, n_wr, n_rd, n_err, n_b2b, n_ignored, n_rd_ok, n_rd_bad, n_pin_err,
              cg_xfer.get_inst_coverage(), cg_err.get_inst_coverage(), cg_ahb.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
