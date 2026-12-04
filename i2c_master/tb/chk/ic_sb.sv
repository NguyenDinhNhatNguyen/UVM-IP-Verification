// Scoreboard of the I2C master, one step per clock (values before the clock edge).
//  - Register model: PRER, CTR, TXR read-back, reset values, CR writes while EN = 0 are ignored.
//  - Command model: every CR write that starts a command pushes the expected bus events (START, byte, STOP).
//    The bus is decoded from SCL and SDA and compared with them (data, ACK bit, order).
//  - Slave model items are paired with the decoded bus bytes (end to end: TXR -> bus -> slave, slave -> bus -> RXR).
//  - Status: SR.TIP, SR.IF, SR.Busy, SR.RxACK, SR.AL and wb_inta_o are checked when the core has settled.
//  - SCL period of every byte is checked against PRER.
// Written from docs/spec.md of this folder.
`uvm_analysis_imp_decl(_slv)

class ic_sb extends uvm_scoreboard;

  `uvm_component_utils(ic_sb)

  uvm_analysis_imp     #(ic_cycle, ic_sb)    cyc_imp;
  uvm_analysis_imp_slv #(ic_slv_item, ic_sb) slv_imp;

  ic_cfg cfg;

  typedef enum {EV_START, EV_BYTE_W, EV_BYTE_R, EV_STOP} ev_e;
  typedef struct { ev_e kind; bit [7:0] data; bit ackb; } ev_t;
  typedef struct { ev_e kind; bit [7:0] data; bit ackbit; bit [7:0] intent; bit is_addr; } bus_t;

  ev_t              exp_q[$];
  bus_t             bus_q[$];
  ic_slv_item       slv_q[$];
  int unsigned      pair_n;

  // register and status model
  bit [15:0]        m_prer;
  bit [7:0]         m_ctr, m_txr;
  bit               if_exp, cmd_rdwr, cmd_tip, quiet, rd_valid, cr_clean, last_ack_bit;
  bit [7:0]         last_rd_slv;
  int unsigned      clk_n, last_act, last_cr_wr, last_ctr_wr;

  // bus decode
  bit               prev_scl, prev_sda, busy_dec, in_byte, inta_bad;
  int unsigned      bitcnt, byte_idx;
  bit [7:0]         shreg;
  int unsigned      rise_clk[9];

  // transfer bookkeeping and coverage variables
  bit               xf_active, xf_dir, xf_addr_nack, xf_data_nack;
  int unsigned      xf_rs, xf_nbytes;
  bit [1:0]         c_kind, c_outcome;
  int unsigned      c_nbytes;
  bit [15:0]        c_prer;
  bit               c_ien, c_stretch;
  bit [2:0]         c_adr;
  bit               c_wr;

  int unsigned n_reg_rd, n_reg_ok, n_reg_bad, n_wr, n_bus_start, n_bus_stop, n_bus_wr, n_bus_rd, n_bus_bad, n_slv_ok,
               n_slv_bad, n_sr_chk, n_sr_bad, n_inta_bad, n_xfers, n_per_ok, n_per_bad, n_cr_ignored;
  int          lag_min = 100000, lag_max = -100000;

  covergroup cg_xfer;
    cp_kind:    coverpoint c_kind    { bins write = {0}; bins read = {1}; bins write_then_read = {2}; }
    cp_nbytes:  coverpoint c_nbytes  { bins none = {0}; bins one = {1}; bins two = {2}; bins three_four = {[3:4]}; bins five_up = {[5:16]}; }
    cp_outcome: coverpoint c_outcome { bins ack = {0}; bins addr_nack = {1}; bins data_nack = {2}; }
  endgroup

  covergroup cg_cfg;
    cp_prer:    coverpoint c_prer    { bins p3 = {3}; bins p4_9 = {[4:9]}; bins p10_31 = {[10:31]}; bins p32_up = {[32:$]}; }
    cp_ien:     coverpoint c_ien     { bins off = {0}; bins on = {1}; }
    cp_stretch: coverpoint c_stretch { bins none = {0}; bins stretched = {1}; }
  endgroup

  covergroup cg_wb;
    cp_adr: coverpoint c_adr { bins a[] = {[0:7]}; }
    cp_rw:  coverpoint c_wr  { bins rd = {0}; bins wr = {1}; }
    cx_adr_rw: cross cp_adr, cp_rw;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    slv_imp = new("slv_imp", this);
    cg_xfer = new;
    cg_cfg  = new;
    cg_wb   = new;
    prev_scl = 1; prev_sda = 1;
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(ic_cfg)::get(this, "", "TB_CONFIG", cfg))
      `uvm_fatal(get_name(), "Could not retrieve ic_cfg TB_CONFIG")
  endfunction

  //--------------------------------------------------------------------------------------------------------
  // helpers
  //--------------------------------------------------------------------------------------------------------
  // 1 when the core has had time to finish everything after the last command or bus edge.
  // The ACK slot keeps SCL high for about 2 * (PRER + 1) clocks without any bus edge, so the limit is above that.
  function bit settled();
    return exp_q.size() == 0 && (clk_n - last_act) >= (3 * m_prer + 20) && (clk_n - last_cr_wr) >= 6;
  endfunction

  function void push_ev(ev_e k, bit [7:0] d = 0, bit a = 0);
    ev_t e; e.kind = k; e.data = d; e.ackb = a;
    exp_q.push_back(e);
  endfunction

  function void check_drain();
    if (exp_q.size() == 0 && cmd_rdwr) begin cmd_rdwr = 0; if_exp = 1; end
  endfunction

  function void reg_cmp(string what, bit [7:0] e, bit [7:0] a);
    n_reg_rd++;
    if (e === a) begin
      n_reg_ok++;
      `uvm_info(get_name(), $sformatf("REG   READ  %-9s EXPECTED=0x%02h ACTUAL=0x%02h MATCHED", what, e, a), UVM_NONE)
    end
    else begin
      n_reg_bad++;
      `uvm_error(get_name(), $sformatf("REG   READ  %-9s EXPECTED=0x%02h ACTUAL=0x%02h MISMATCHED", what, e, a))
    end
  endfunction

  function void bus_err(string msg);
    n_bus_bad++;
    `uvm_error(get_name(), msg)
  endfunction

  //--------------------------------------------------------------------------------------------------------
  // slave items
  //--------------------------------------------------------------------------------------------------------
  function void write_slv(ic_slv_item it);
    slv_q.push_back(it);
    if (it.is_tx) begin last_rd_slv = it.data; rd_valid = 1; end
    try_pair();
  endfunction

  function void try_pair();
    while (bus_q.size() > pair_n && slv_q.size() > pair_n) begin
      bus_t b = bus_q[pair_n];
      ic_slv_item s = slv_q[pair_n];
      bit ok = 1;
      if (s.data !== b.data) ok = 0;
      if (s.acked !== !b.ackbit) ok = 0;
      if (b.kind == EV_BYTE_W && s.is_tx) ok = 0;
      if (b.kind == EV_BYTE_R && !s.is_tx) ok = 0;
      if (b.kind == EV_BYTE_W && !s.is_tx && s.data !== b.intent) ok = 0;
      if (ok) begin
        n_slv_ok++;
        if (s.is_tx)
          `uvm_info(get_name(), $sformatf("SLAVE sent     byte 0x%02h, seen on the bus 0x%02h, master %s  MATCHED", s.data, b.data, s.acked ? "ACK" : "NACK"), UVM_NONE)
        else
          `uvm_info(get_name(), $sformatf("SLAVE received %s EXPECTED (TXR)=0x%02h ACTUAL=0x%02h, slave %s  MATCHED",
                    s.is_addr ? "address" : "data   ", b.intent, s.data, s.acked ? "ACK" : "NACK"), UVM_NONE)
      end
      else begin
        n_slv_bad++;
        `uvm_error(get_name(), $sformatf("SLAVE byte MISMATCHED: slave %s data=0x%02h acked=%0d, bus data=0x%02h ack_bit=%0d, TXR intent=0x%02h",
                   s.is_tx ? "sent" : "received", s.data, s.acked, b.data, b.ackbit, b.intent))
      end
      pair_n++;
    end
  endfunction

  function void flush_pairs(string where);
    try_pair();
    if (bus_q.size() != slv_q.size()) begin
      n_slv_bad++;
      `uvm_error(get_name(), $sformatf("SLAVE and bus decoder disagree at %s: %0d bytes on the bus, %0d seen by the slave", where, bus_q.size(), slv_q.size()))
    end
    bus_q.delete(); slv_q.delete(); pair_n = 0;
  endfunction

  //--------------------------------------------------------------------------------------------------------
  // one clock
  //--------------------------------------------------------------------------------------------------------
  function void write(ic_cycle c);
    clk_n++;
    if (c.rst) begin
      do_reset();
      prev_scl = c.scl; prev_sda = c.sda;
      return;
    end
    if (c.ack) wb_access(c);
    decode_bus(c);
    check_inta(c);
  endfunction

  function void do_reset();
    m_prer = 16'hFFFF; m_ctr = 0; m_txr = 0;
    exp_q.delete(); bus_q.delete(); slv_q.delete(); pair_n = 0;
    if_exp = 0; cmd_rdwr = 0; cmd_tip = 0; quiet = 1; rd_valid = 0; cr_clean = 1; last_ack_bit = 0;
    busy_dec = 0; in_byte = 0; bitcnt = 0; xf_active = 0; inta_bad = 0;
    last_act = clk_n; last_cr_wr = clk_n; last_ctr_wr = clk_n;
  endfunction

  //--------------------------------------------------------------------------------------------------------
  // Wishbone access (sampled in the clock where wb_ack_o is high)
  //--------------------------------------------------------------------------------------------------------
  function void wb_access(ic_cycle c);
    c_adr = c.adr; c_wr = c.we;
    cg_wb.sample();
    if (c.we) begin
      n_wr++;
      case (c.adr)
        3'd0: begin m_prer[7:0]  = c.dat_i; `uvm_info(get_name(), $sformatf("REG   WRITE PRERlo    0x%02h", c.dat_i), UVM_NONE); end
        3'd1: begin m_prer[15:8] = c.dat_i; `uvm_info(get_name(), $sformatf("REG   WRITE PRERhi    0x%02h", c.dat_i), UVM_NONE); end
        3'd2: begin m_ctr = c.dat_i; last_ctr_wr = clk_n; `uvm_info(get_name(), $sformatf("REG   WRITE CTR       0x%02h (EN=%0b IEN=%0b)", c.dat_i, c.dat_i[7], c.dat_i[6]), UVM_NONE); end
        3'd3: begin m_txr = c.dat_i; `uvm_info(get_name(), $sformatf("REG   WRITE TXR       0x%02h", c.dat_i), UVM_NONE); end
        3'd4: cr_write(c.dat_i);
        default: `uvm_info(get_name(), $sformatf("REG   WRITE adr=%0d 0x%02h (read-only or reserved, no effect)", c.adr, c.dat_i), UVM_NONE)
      endcase
    end
    else begin
      case (c.adr)
        3'd0: reg_cmp("PRERlo", m_prer[7:0], c.dat_o);
        3'd1: reg_cmp("PRERhi", m_prer[15:8], c.dat_o);
        3'd2: reg_cmp("CTR", m_ctr, c.dat_o);
        3'd3: begin
          if (settled() && rd_valid) reg_cmp("RXR", last_rd_slv, c.dat_o);
          else `uvm_info(get_name(), $sformatf("REG   READ  RXR       0x%02h (not checked, no settled read byte)", c.dat_o), UVM_HIGH)
        end
        3'd4: sr_read(c.dat_o);
        3'd5: reg_cmp("TXR", m_txr, c.dat_o);
        3'd6: begin
          if (cr_clean) reg_cmp("CR", 8'h00, c.dat_o);
          else `uvm_info(get_name(), $sformatf("REG   READ  CR        0x%02h (not checked)", c.dat_o), UVM_HIGH)
        end
        3'd7: reg_cmp("RESERVED", 8'h00, c.dat_o);
      endcase
    end
  endfunction

  function void cr_write(bit [7:0] v);
    last_cr_wr = clk_n;
    cr_clean = 0; quiet = 0;
    if (!m_ctr[7]) begin
      n_cr_ignored++;
      `uvm_info(get_name(), $sformatf("REG   WRITE CR        0x%02h (EN=0, ignored, no bus activity expected)", v), UVM_NONE)
      return;
    end
    `uvm_info(get_name(), $sformatf("REG   WRITE CR        0x%02h (STA=%0b STO=%0b RD=%0b WR=%0b ACK=%0b IACK=%0b)",
              v, v[7], v[6], v[5], v[4], v[3], v[0]), UVM_NONE)
    if (v[0]) if_exp = 0;
    if (v[5] | v[4] | v[6]) begin
      if (v[7]) push_ev(EV_START);
      if (v[5])      push_ev(EV_BYTE_R, 0, v[3]);
      else if (v[4]) begin push_ev(EV_BYTE_W, m_txr, 0); rd_valid = 0; end
      if (v[6]) push_ev(EV_STOP);
      cmd_rdwr = 1;                      // every command ends with IF = 1 (a STOP only command too)
      cmd_tip  = v[5] | v[4];            // TIP follows RD or WR only
    end
  endfunction

  function void sr_read(bit [7:0] sr);
    bit [7:0] e;
    bit       tip_must;
    tip_must = cmd_tip && exp_q.size() > 0;
    if (sr[5]) begin n_sr_bad++; `uvm_error(get_name(), $sformatf("SR    READ  0x%02h: AL (arbitration lost) is 1, no other master on the bus", sr)); end
    if (tip_must && !sr[1]) begin
      n_sr_bad++;
      `uvm_error(get_name(), $sformatf("SR    READ  0x%02h: TIP is 0 while %0d bus events of the command are still expected", sr, exp_q.size()))
    end
    if (quiet) begin
      n_sr_chk++;
      if (sr === 8'h00) `uvm_info(get_name(), "SR    READ  EXPECTED=0x00 (reset value) ACTUAL=0x00 MATCHED", UVM_NONE)
      else begin n_sr_bad++; `uvm_error(get_name(), $sformatf("SR    READ  EXPECTED=0x00 (reset value) ACTUAL=0x%02h MISMATCHED", sr)); end
    end
    else if (settled()) begin
      n_sr_chk++;
      e = {last_ack_bit, busy_dec, 1'b0, 3'b000, 1'b0, if_exp};
      if (sr === e)
        `uvm_info(get_name(), $sformatf("SR    READ  EXPECTED=0x%02h (RxACK=%0b Busy=%0b TIP=0 IF=%0b) ACTUAL=0x%02h MATCHED", e, e[7], e[6], e[0], sr), UVM_NONE)
      else begin
        n_sr_bad++;
        `uvm_error(get_name(), $sformatf("SR    READ  EXPECTED=0x%02h (RxACK=%0b Busy=%0b TIP=0 IF=%0b) ACTUAL=0x%02h MISMATCHED", e, e[7], e[6], e[0], sr))
      end
    end
    else `uvm_info(get_name(), $sformatf("SR    READ  0x%02h (command in progress, only TIP and AL checked)", sr), UVM_HIGH)
  endfunction

  function void check_inta(ic_cycle c);
    bit bad = 0;
    string why;
    if (!m_ctr[6] && (clk_n - last_ctr_wr) >= 3 && c.inta) begin bad = 1; why = "wb_inta_o is 1 while IEN = 0"; end
    else if (settled() && (clk_n - last_ctr_wr) >= 6 && c.inta !== (if_exp && m_ctr[6])) begin
      bad = 1; why = $sformatf("wb_inta_o=%0b, expected %0b (IF=%0b IEN=%0b)", c.inta, if_exp && m_ctr[6], if_exp, m_ctr[6]);
    end
    if (bad && !inta_bad) begin n_inta_bad++; `uvm_error(get_name(), {"INTA  ", why}); end
    inta_bad = bad;
  endfunction

  //--------------------------------------------------------------------------------------------------------
  // bus decode
  //--------------------------------------------------------------------------------------------------------
  function void decode_bus(ic_cycle c);
    if (c.scl != prev_scl || c.sda != prev_sda) begin last_act = clk_n; quiet = 0; end
    if (c.scl && prev_scl && prev_sda && !c.sda)       bus_start();
    else if (c.scl && prev_scl && !prev_sda && c.sda)  bus_stop();
    else if (c.scl && !prev_scl)                       bus_rise(c.sda);
    prev_scl = c.scl; prev_sda = c.sda;
  endfunction

  function void bus_start();
    n_bus_start++;
    if (exp_q.size() == 0 || exp_q[0].kind != EV_START)
      bus_err("BUS   START  seen but not expected (no START in the commands written to CR)");
    else begin
      void'(exp_q.pop_front());
      `uvm_info(get_name(), busy_dec ? "BUS   REPEATED START  MATCHED" : "BUS   START  MATCHED", UVM_NONE)
    end
    if (busy_dec) xf_rs++;
    else begin
      flush_pairs("a new START");
      xf_active = 1; xf_rs = 0; xf_nbytes = 0; xf_addr_nack = 0; xf_data_nack = 0;
    end
    busy_dec = 1; in_byte = 1; bitcnt = 0; byte_idx = 0;
    check_drain();
  endfunction

  function void bus_stop();
    n_bus_stop++;
    if (exp_q.size() == 0 || exp_q[0].kind != EV_STOP)
      bus_err("BUS   STOP   seen but not expected (no STO in the commands written to CR)");
    else begin
      void'(exp_q.pop_front());
      `uvm_info(get_name(), "BUS   STOP   MATCHED", UVM_NONE)
    end
    if (bitcnt > 1) bus_err($sformatf("BUS   STOP in the middle of a byte (%0d bits seen)", bitcnt));   // 1: the SCL rise of the STOP itself
    if (xf_active) begin
      n_xfers++;
      c_kind    = (xf_rs > 0) ? 2'd2 : (xf_dir ? 2'd1 : 2'd0);
      c_nbytes  = xf_nbytes;
      c_outcome = xf_addr_nack ? 2'd1 : (xf_data_nack ? 2'd2 : 2'd0);
      c_prer    = m_prer; c_ien = m_ctr[6]; c_stretch = (cfg.stretch_max > 0);
      cg_xfer.sample();
      cg_cfg.sample();
      xf_active = 0;
    end
    busy_dec = 0; in_byte = 0; bitcnt = 0;
    flush_pairs("a STOP");
    check_drain();
  endfunction

  function void bus_rise(bit d);
    ev_t ev;
    bus_t b;
    int unsigned base, dt;
    if (!in_byte) return;
    rise_clk[bitcnt] = clk_n;
    bitcnt++;
    if (bitcnt <= 8) begin shreg = {shreg[6:0], d}; return; end
    // 9th clock: ACK slot, the byte is complete
    last_ack_bit = d;
    bitcnt = 0;
    if (cfg.stretch_max == 0) begin
      base = 5 * (m_prer + 1);
      for (int i = 1; i < 9; i++) begin
        dt = rise_clk[i] - rise_clk[i-1];
        lag_min = (int'(dt) - int'(base) < lag_min) ? int'(dt) - int'(base) : lag_min;
        lag_max = (int'(dt) - int'(base) > lag_max) ? int'(dt) - int'(base) : lag_max;
        if (dt >= base && dt <= base + m_prer + 16) n_per_ok++;
        else begin
          n_per_bad++;
          `uvm_error(get_name(), $sformatf("BUS   SCL period %0d clocks (PRER=%0d), allowed %0d to %0d MISMATCHED", dt, m_prer, base, base + m_prer + 16))
        end
      end
    end
    b.data = shreg; b.ackbit = d; b.intent = 0; b.is_addr = (byte_idx == 0);
    if (exp_q.size() == 0 || (exp_q[0].kind != EV_BYTE_W && exp_q[0].kind != EV_BYTE_R)) begin
      bus_err($sformatf("BUS   byte 0x%02h seen but not expected (no RD or WR command)", shreg));
      b.kind = EV_BYTE_W;
    end
    else begin
      ev = exp_q.pop_front();
      b.kind = ev.kind; b.intent = ev.data;
      if (ev.kind == EV_BYTE_W) begin
        n_bus_wr++;
        if (shreg === ev.data)
          `uvm_info(get_name(), $sformatf("BUS   WRITE byte EXPECTED (TXR)=0x%02h ACTUAL (SDA)=0x%02h, ACK slot %s  MATCHED", ev.data, shreg, d ? "NACK" : "ACK"), UVM_NONE)
        else
          bus_err($sformatf("BUS   WRITE byte EXPECTED (TXR)=0x%02h ACTUAL (SDA)=0x%02h MISMATCHED", ev.data, shreg));
      end
      else begin
        n_bus_rd++;
        if (d === ev.ackb)
          `uvm_info(get_name(), $sformatf("BUS   READ  byte 0x%02h, EXPECTED master ACK bit=%0b ACTUAL=%0b  MATCHED", shreg, ev.ackb, d), UVM_NONE)
        else
          bus_err($sformatf("BUS   READ  byte 0x%02h, EXPECTED master ACK bit=%0b ACTUAL=%0b MISMATCHED", shreg, ev.ackb, d));
      end
    end
    // transfer bookkeeping
    if (byte_idx == 0) begin
      if (xf_rs == 0) xf_dir = shreg[0];
      if (d) xf_addr_nack = 1;
    end
    else begin
      xf_nbytes++;
      if (d && !xf_dir && xf_rs == 0) xf_data_nack = 1;
      if (d && b.kind == EV_BYTE_W && xf_rs > 0 && !xf_dir) xf_data_nack = 1;
    end
    byte_idx++;
    bus_q.push_back(b);
    try_pair();
    check_drain();
  endfunction

  function void report_phase(uvm_phase phase);
    if (exp_q.size() != 0)
      `uvm_error(get_name(), $sformatf("%0d expected bus events never appeared on the bus", exp_q.size()))
    `uvm_info(get_name(), $sformatf("summary: transfers=%0d bus_start=%0d bus_stop=%0d bus_write_bytes=%0d bus_read_bytes=%0d bus_errors=%0d slave_pairs_ok=%0d slave_pairs_bad=%0d reg_reads_ok=%0d reg_reads_bad=%0d sr_checked=%0d sr_bad=%0d inta_errors=%0d cr_ignored=%0d period_ok=%0d period_bad=%0d scl_lag_min=%0d scl_lag_max=%0d cg_xfer=%0.1f%% cg_cfg=%0.1f%% cg_wb=%0.1f%%",
              n_xfers, n_bus_start, n_bus_stop, n_bus_wr, n_bus_rd, n_bus_bad, n_slv_ok, n_slv_bad, n_reg_ok, n_reg_bad, n_sr_chk, n_sr_bad, n_inta_bad, n_cr_ignored,
              n_per_ok, n_per_bad, lag_min, lag_max, cg_xfer.get_inst_coverage(), cg_cfg.get_inst_coverage(), cg_wb.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
