// Reference model of uart_fifo, one step per clock (state before the clock edge), written from the rules of
// docs/spec.md: two FIFO queues, a transmitter and a receiver state machine with bit counters, sticky flags.
// A second check compares every byte the model receives from rxd with the byte the testbench sent.
`uvm_analysis_imp_decl(_sent)

class uf_sb extends uvm_scoreboard;

  `uvm_component_utils(uf_sb)

  localparam int unsigned DIV = 8;

  uvm_analysis_imp #(uf_cycle, uf_sb)     cyc_imp;
  uvm_analysis_imp_sent #(uf_tlm, uf_sb)  sent_imp;

  bit [7:0]    tq[$], rq[$], sent_q[$];
  bit          known;
  // transmitter
  int          t_st;                       // 0 idle, 1 start, 2 data, 3 stop
  int unsigned t_cnt, t_bit;
  bit [7:0]    t_sh;
  bit          m_txd;
  // receiver
  int          r_st;
  int unsigned r_cnt, r_bit, idle_cnt = 1000;
  bit [7:0]    r_sh;
  bit          r1, r2, armed;
  bit          m_txovf, m_rxovf, m_ferr;

  int unsigned n_chk, n_ok, n_bad, n_rx_byte, n_rx_cross_bad, n_tx_byte, n_txovf, n_rxovf, n_ferr, n_drop, n_rst;

  // coverage variables
  bit [2:0]    c_txlvl, c_rxlvl, c_pop;
  bit [2:0]    c_flag;
  bit [1:0]    c_val;
  bit          c_b2b;

  covergroup cg_tx;
    cp_lvl: coverpoint c_txlvl { bins first = {0}; bins mid = {1}; bins fifteen = {2}; bins full_drop = {3}; }
  endgroup

  covergroup cg_rx;
    cp_lvl: coverpoint c_rxlvl { bins first = {0}; bins mid = {1}; bins fifteen = {2}; bins full_drop = {3}; }
    cp_val: coverpoint c_val   { bins zero = {0}; bins ones = {1}; bins other = {2}; }
  endgroup

  covergroup cg_pop;
    cp_p: coverpoint c_pop { bins pop_empty = {0}; bins pop_data = {1}; bins pop_with_push = {2}; }
  endgroup

  covergroup cg_flags;
    cp_f: coverpoint c_flag { bins tx_ovf_set = {0}; bins rx_ovf_set = {1}; bins ferr_set = {2};
                              bins clr_tx = {3}; bins clr_rx = {4}; bins clr_ferr = {5}; bins clr_with_new_event = {6}; }
  endgroup

  covergroup cg_frame;
    cp_b2b: coverpoint c_b2b { bins back_to_back = {1}; bins gap = {0}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp  = new("cyc_imp", this);
    sent_imp = new("sent_imp", this);
    cg_tx    = new;
    cg_rx    = new;
    cg_pop   = new;
    cg_flags = new;
    cg_frame = new;
  endfunction

  function void write_sent(uf_tlm f);
    sent_q.push_back(f.rbyte);
  endfunction

  function void restart();
    tq.delete(); rq.delete();
    t_st = 0; t_cnt = 0; t_bit = 0; t_sh = 0; m_txd = 1;
    r_st = 0; r_cnt = 0; r_bit = 0; r_sh = 0; r1 = 1; r2 = 1; armed = 1; idle_cnt = 1000;
    m_txovf = 0; m_rxovf = 0; m_ferr = 0;
    sent_q.delete();
  endfunction

  function void write(uf_cycle c);
    bit        t_start, rx_stop_ev, rx_push, rx_drop, rx_ferr, tx_drop, ex, rx_pop_ok;
    bit [7:0]  rb;

    if (c.rst) begin
      restart(); known = 1; n_rst++;
      return;
    end
    if (!known) return;

    // ---- checks of the state before this edge
    n_chk++;
    ex = (c.tx_full === (tq.size() == 16)) && (c.tx_empty === (tq.size() == 0)) &&
         (c.rx_full === (rq.size() == 16)) && (c.rx_empty === (rq.size() == 0)) &&
         (c.txd === m_txd) && (c.tx_ovf === m_txovf) && (c.rx_ovf === m_rxovf) && (c.ferr === m_ferr) &&
         (rq.size() == 0 || c.rx_dout === rq[0]);
    if (ex) begin
      n_ok++;
      `uvm_info(get_name(), $sformatf("CLOCK #%0d push=%0b pop=%0b clr=%0b: tx_cnt=%0d rx_cnt=%0d txd=%0b flags(tx_ovf=%0b rx_ovf=%0b ferr=%0b) MATCHED",
                n_chk, c.push, c.pop, c.clr, tq.size(), rq.size(), m_txd, m_txovf, m_rxovf, m_ferr),
                (c.push || c.pop || c.clr || (n_chk <= 40)) ? UVM_NONE : UVM_HIGH)
    end else begin
      n_bad++;
      `uvm_error(get_name(), $sformatf("CLOCK #%0d: EXPECTED tx_full=%0b tx_empty=%0b rx_full=%0b rx_empty=%0b txd=%0b tx_ovf=%0b rx_ovf=%0b ferr=%0b rx_dout=0x%02h  ACTUAL tx_full=%0b tx_empty=%0b rx_full=%0b rx_empty=%0b txd=%0b tx_ovf=%0b rx_ovf=%0b ferr=%0b rx_dout=0x%02h  MISMATCHED",
                 n_chk, (tq.size() == 16), (tq.size() == 0), (rq.size() == 16), (rq.size() == 0), m_txd, m_txovf, m_rxovf, m_ferr,
                 (rq.size() > 0) ? rq[0] : 8'hxx, c.tx_full, c.tx_empty, c.rx_full, c.rx_empty, c.txd, c.tx_ovf, c.rx_ovf, c.ferr, c.rx_dout))
    end

    // ---- events of this edge, decided from the state before the edge
    tx_drop = c.push && (tq.size() == 16);
    t_start = (t_st == 0 || (t_st == 3 && t_cnt == DIV - 1)) && (tq.size() > 0);
    rx_stop_ev = (r_st == 3) && (r_cnt == DIV - 1);
    rx_push = rx_stop_ev && r2 && (rq.size() < 16);
    rx_drop = rx_stop_ev && r2 && (rq.size() == 16);
    rx_ferr = rx_stop_ev && !r2;
    rx_pop_ok = c.pop && (rq.size() > 0);

    // coverage
    if (c.push) begin
      c_txlvl = (tq.size() == 16) ? 3'd3 : (tq.size() == 15) ? 3'd2 : (tq.size() == 0) ? 3'd0 : 3'd1; cg_tx.sample();
    end
    if (c.pop) begin
      c_pop = (rq.size() == 0) ? 3'd0 : c.push ? 3'd2 : 3'd1; cg_pop.sample();
    end
    if (tx_drop)  begin c_flag = 0; cg_flags.sample(); n_txovf++; end
    if (rx_drop)  begin c_flag = 1; cg_flags.sample(); n_rxovf++; n_drop++; end
    if (rx_ferr)  begin c_flag = 2; cg_flags.sample(); n_ferr++; end
    if (c.clr) begin
      if (m_txovf) begin c_flag = 3; cg_flags.sample(); end
      if (m_rxovf) begin c_flag = 4; cg_flags.sample(); end
      if (m_ferr)  begin c_flag = 5; cg_flags.sample(); end
      if (tx_drop || rx_drop || rx_ferr) begin c_flag = 6; cg_flags.sample(); end
    end

    // ---- receiver bytes: pushes into the FIFO and drops are compared with the byte sent by the testbench
    if (rx_stop_ev && r2) begin
      n_rx_byte++;
      if (sent_q.size() == 0 || sent_q[0] !== r_sh) begin
        n_rx_cross_bad++;
        `uvm_error(get_name(), $sformatf("RX byte: model received 0x%02h, testbench sent %s  MISMATCHED", r_sh, (sent_q.size() > 0) ? $sformatf("0x%02h", sent_q[0]) : "nothing"))
      end else begin
        `uvm_info(get_name(), $sformatf("RX byte #%0d: EXPECTED (sent by testbench) 0x%02h ACTUAL (decoded from rxd) 0x%02h MATCHED%s", n_rx_byte, sent_q[0], r_sh, rx_drop ? ", FIFO full, byte dropped" : ""), UVM_NONE)
      end
      if (sent_q.size() > 0) void'(sent_q.pop_front());
      c_rxlvl = (rq.size() == 16) ? 3'd3 : (rq.size() == 15) ? 3'd2 : (rq.size() == 0) ? 3'd0 : 3'd1; cg_rx.sample();
      c_val = (r_sh == 0) ? 2'd0 : (r_sh == 8'hFF) ? 2'd1 : 2'd2; cg_rx.sample();
    end

    // ---- model update: the pop uses the state before the edge, then transmitter
    if (rx_pop_ok) void'(rq.pop_front());
    case (t_st)
      0: ;
      1: if (t_cnt == DIV - 1) begin t_cnt = 0; m_txd = t_sh[0]; t_sh = {1'b1, t_sh[7:1]}; t_bit = 0; t_st = 2; end else t_cnt++;
      2: if (t_cnt == DIV - 1) begin
           t_cnt = 0;
           if (t_bit == 7) begin m_txd = 1; t_st = 3; end
           else begin m_txd = t_sh[0]; t_sh = {1'b1, t_sh[7:1]}; t_bit++; end
         end else t_cnt++;
      3: if (t_cnt == DIV - 1) begin t_cnt = 0; t_st = 0; end else t_cnt++;
    endcase
    if (t_start) begin
      t_sh = tq.pop_front(); m_txd = 0; t_cnt = 0; t_st = 1; n_tx_byte++;
    end
    if (c.push && !tx_drop) tq.push_back(c.din);
    if (tx_drop) m_txovf = 1;

    // ---- model update: receiver
    case (r_st)
      0: begin
           if (r2) armed = 1;
           else if (armed) begin r_st = 1; r_cnt = 0; c_b2b = (idle_cnt <= DIV / 2 + 2); cg_frame.sample(); end
           idle_cnt++;
         end
      1: if (r_cnt == DIV / 2 - 1) begin r_cnt = 0; if (!r2) begin r_st = 2; r_bit = 0; end else r_st = 0; end else r_cnt++;
      2: if (r_cnt == DIV - 1) begin
           r_cnt = 0; r_sh = {r2, r_sh[7:1]};
           if (r_bit == 7) r_st = 3;
           r_bit++;
         end else r_cnt++;
      3: if (r_cnt == DIV - 1) begin
           r_cnt = 0; r_st = 0; idle_cnt = 0;
           if (r2) begin
             if (rx_push) rq.push_back(r_sh);
           end else armed = 0;
         end else r_cnt++;
    endcase
    if (rx_ferr) m_ferr = 1;
    if (rx_drop) m_rxovf = 1;
    r2 = r1; r1 = c.rxd;

    // ---- sticky flags: clr_flags clears, a new event in the same clock wins
    if (c.clr) begin
      if (!tx_drop) m_txovf = 0;
      if (!rx_drop) m_rxovf = 0;
      if (!rx_ferr) m_ferr = 0;
    end
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: clocks_checked=%0d matched=%0d mismatched=%0d resets=%0d tx_bytes=%0d rx_bytes=%0d rx_vs_sent_mismatched=%0d tx_overflows=%0d rx_overflows=%0d frame_errors=%0d cg_tx=%0.1f%% cg_rx=%0.1f%% cg_pop=%0.1f%% cg_flags=%0.1f%% cg_frame=%0.1f%%",
              n_chk, n_ok, n_bad, n_rst, n_tx_byte, n_rx_byte, n_rx_cross_bad, n_txovf, n_rxovf, n_ferr,
              cg_tx.get_inst_coverage(), cg_rx.get_inst_coverage(), cg_pop.get_inst_coverage(), cg_flags.get_inst_coverage(), cg_frame.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
