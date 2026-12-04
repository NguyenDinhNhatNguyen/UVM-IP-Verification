// Reference model of the divider, one step per clock edge (state before the edge), written from the rules of
// docs/spec.md. A second, independent check measures the period and the high time of clk_out in half clocks.
class cd_sb extends uvm_scoreboard;

  `uvm_component_utils(cd_sb)

  uvm_analysis_imp #(cd_cycle, cd_sb) cyc_imp;

  // model state
  bit          known, m_neg_ok, m_pos, m_neg, m_prev_out;
  bit [7:0]    m_div, m_cnt;
  int unsigned n_chk, n_ok, n_bad, n_rst, n_wr, n_per, n_per_bad, n_high, n_high_bad;

  // measurement in half clocks (one count per clock edge)
  int unsigned ev, last_rise;
  bit          rise_ok;

  // coverage variables
  bit [3:0]    c_d;
  bit [1:0]    c_par;
  bit          c_lvl, c_rb;

  function bit [7:0] eff();
    return (m_div < 2) ? 8'd2 : m_div;
  endfunction

  function bit exp_out();
    return eff() % 2 ? (m_pos & m_neg) : m_pos;
  endfunction

  covergroup cg_div;
    cp_d: coverpoint c_d { bins le1 = {0}; bins d2 = {1}; bins d3 = {2}; bins d4 = {3}; bins odd_5_15 = {4}; bins even_6_16 = {5};
                           bins mid = {6}; bins d255 = {7}; bins other = {8}; }
  endgroup

  covergroup cg_wr;
    cp_par: coverpoint c_par { bins even_to_odd = {0}; bins odd_to_even = {1}; bins same = {2}; }
    cp_lvl: coverpoint c_lvl { bins out_low = {0}; bins out_high = {1}; }
    cx: cross cp_par, cp_lvl;
  endgroup

  covergroup cg_rst;
    cp_rb: coverpoint c_rb { bins reset_mid_run = {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_div  = new;
    cg_wr   = new;
    cg_rst  = new;
  endfunction

  function void restart();
    rise_ok = 0;
  endfunction

  function void write(cd_cycle c);
    bit        ex;
    bit [7:0]  d, hi, nx, nw;

    ev++;

    if (known) begin
      n_chk++;
      ex = exp_out();
      if (c.out === ex) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("EDGE #%0d %s rst=%0b we=%0b div=%0d: EXPECTED out=%0b ACTUAL out=%0b MATCHED",
                  n_chk, c.pe ? "pos" : "neg", c.rst, c.we, c.div, ex, c.out), (c.we || c.rst || n_chk <= 60) ? UVM_NONE : UVM_HIGH)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("EDGE #%0d %s rst=%0b we=%0b div=%0d: EXPECTED out=%0b ACTUAL out=%0b MISMATCHED",
                   n_chk, c.pe ? "pos" : "neg", c.rst, c.we, c.div, ex, c.out))
      end

      // measurement: a change of out seen at this edge happened at the previous edge, (ev - 1)
      if (c.out !== m_prev_out) begin
        if (c.out) begin
          if (rise_ok) begin
            if (ev - 1 - last_rise == 2 * eff()) n_per++;
            else begin
              n_per_bad++;
              `uvm_error(get_name(), $sformatf("PERIOD: EXPECTED %0d half clocks ACTUAL %0d MISMATCHED (ratio %0d)", 2 * eff(), ev - 1 - last_rise, eff()))
            end
          end
          last_rise = ev - 1; rise_ok = 1;
        end else if (rise_ok) begin
          if (ev - 1 - last_rise == eff()) n_high++;
          else begin
            n_high_bad++;
            `uvm_error(get_name(), $sformatf("HIGH TIME: EXPECTED %0d half clocks ACTUAL %0d MISMATCHED (ratio %0d)", eff(), ev - 1 - last_rise, eff()))
          end
        end
      end
      m_prev_out = c.out;
    end

    // next state of the model
    if (!c.pe) begin
      if (known) m_neg = m_pos;
    end
    else if (c.rst) begin
      if (known && m_cnt != 0) begin c_rb = 1; cg_rst.sample(); end
      known = 1; n_rst++;
      m_div = 8'd2; m_cnt = 0; m_pos = 1;
      restart();
    end
    else if (known) begin
      if (c.we) begin
        n_wr++;
        nw = (c.div < 2) ? 8'd2 : c.div;
        c_par = (!(eff() % 2) && (nw % 2)) ? 2'd0 : ((eff() % 2) && !(nw % 2)) ? 2'd1 : 2'd2;
        c_lvl = c.out;
        cg_wr.sample();
        c_d = (c.div < 2) ? 4'd0 : (c.div == 2) ? 4'd1 : (c.div == 3) ? 4'd2 : (c.div == 4) ? 4'd3 : (c.div == 255) ? 4'd7 :
              (c.div < 16 && c.div % 2) ? 4'd4 : (c.div < 17) ? 4'd5 : (c.div > 100) ? 4'd6 : 4'd8;
        cg_div.sample();
        m_div = c.div; m_cnt = 0; m_pos = 1;
        restart();
      end else begin
        d  = eff();
        hi = (d + 1) >> 1;
        nx = (m_cnt == d - 1) ? 8'd0 : m_cnt + 1;
        m_cnt = nx;
        m_pos = (nx < hi);
      end
    end
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: edges_checked=%0d matched=%0d mismatched=%0d resets=%0d writes=%0d periods_ok=%0d periods_bad=%0d high_ok=%0d high_bad=%0d cg_div=%0.1f%% cg_wr=%0.1f%% cg_rst=%0.1f%%",
              n_chk, n_ok, n_bad, n_rst, n_wr, n_per, n_per_bad, n_high, n_high_bad,
              cg_div.get_inst_coverage(), cg_wr.get_inst_coverage(), cg_rst.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
