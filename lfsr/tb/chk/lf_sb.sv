// Reference model of the LFSR, one step per clock (state before the clock edge), written from the rules of
// docs/spec.md. A second check follows the period of the polynomial 0xB400 (rule F5).
class lf_sb extends uvm_scoreboard;

  `uvm_component_utils(lf_sb)

  uvm_analysis_imp #(lf_cycle, lf_sb) cyc_imp;

  bit [15:0]   m_state;
  bit          known;
  int unsigned n_chk, n_ok, n_bad, n_rst, n_load, n_step, n_period_ok, n_period_bad;

  // period tracking
  bit          per_on;
  bit [15:0]   per_start;
  int unsigned per_cnt;

  // coverage variables
  bit [1:0]    c_ctl, c_taps, c_seed;
  bit          c_rst, c_per;

  covergroup cg_lf;
    cp_ctl:  coverpoint c_ctl  { bins idle = {0}; bins load = {1}; bins step = {2}; bins load_step = {3}; }
    cp_taps: coverpoint c_taps { bins b400 = {0}; bins zero = {1}; bins other = {2}; }
    cx_ctl_taps: cross cp_ctl, cp_taps;
  endgroup

  covergroup cg_seed;
    cp_seed: coverpoint c_seed { bins zero = {0}; bins one = {1}; bins ffff = {2}; bins other = {3}; }
  endgroup

  covergroup cg_rst;
    cp_rst: coverpoint c_rst { bins asserted = {1}; }
  endgroup

  covergroup cg_period;
    cp_per: coverpoint c_per { bins full_period = {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp   = new("cyc_imp", this);
    cg_lf     = new;
    cg_seed   = new;
    cg_rst    = new;
    cg_period = new;
  endfunction

  function void restart(bit [15:0] st, bit [15:0] taps);
    per_start = st; per_cnt = 0; per_on = (taps == 16'hB400);
  endfunction

  function void write(lf_cycle c);
    bit [15:0] nxt;
    bit        ev;

    if (known) begin
      n_chk++;
      ev = c.load || c.rst || (n_chk <= 200);
      if (c.q === m_state) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("STATE #%0d rst=%0b load=%0b seed=0x%04h en=%0b taps=0x%04h: EXPECTED q=0x%04h ACTUAL q=0x%04h MATCHED",
                  n_chk, c.rst, c.load, c.seed, c.en, c.taps, m_state, c.q), ev ? UVM_NONE : UVM_HIGH)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("STATE #%0d rst=%0b load=%0b seed=0x%04h en=%0b taps=0x%04h: EXPECTED q=0x%04h ACTUAL q=0x%04h MISMATCHED",
                   n_chk, c.rst, c.load, c.seed, c.en, c.taps, m_state, c.q))
      end
    end

    // next state of the model
    nxt = m_state;
    if (c.rst) begin
      nxt = 16'h0001; known = 1; n_rst++;
      c_rst = 1; cg_rst.sample();
      restart(nxt, c.taps);
    end
    else if (c.load) begin
      nxt = (c.seed == 16'h0000) ? 16'h0001 : c.seed; n_load++;
      c_seed = (c.seed == 0) ? 2'd0 : (c.seed == 16'h0001) ? 2'd1 : (c.seed == 16'hFFFF) ? 2'd2 : 2'd3;
      cg_seed.sample();
      restart(nxt, c.taps);
    end
    else if (c.en) begin
      nxt = {m_state[14:0], ^(m_state & c.taps)}; n_step++;
      if (c.taps != 16'hB400) per_on = 0;
      if (per_on) begin
        per_cnt++;
        if (nxt == per_start) begin
          if (per_cnt == 65535) begin
            n_period_ok++; c_per = 1; cg_period.sample();
            `uvm_info(get_name(), $sformatf("PERIOD: state 0x%04h came back after EXPECTED 65535 steps, ACTUAL %0d steps  MATCHED", per_start, per_cnt), UVM_NONE)
          end else begin
            n_period_bad++;
            `uvm_error(get_name(), $sformatf("PERIOD: state 0x%04h came back after EXPECTED 65535 steps, ACTUAL %0d steps  MISMATCHED", per_start, per_cnt))
          end
          per_on = 0;
        end
        else if (per_cnt >= 65535) begin
          n_period_bad++;
          `uvm_error(get_name(), $sformatf("PERIOD: state 0x%04h did not come back after 65535 steps MISMATCHED", per_start))
          per_on = 0;
        end
      end
    end

    if (known && !c.rst) begin
      c_taps = (c.taps == 16'hB400) ? 2'd0 : (c.taps == 16'h0000) ? 2'd1 : 2'd2;
      c_ctl  = (c.load && c.en) ? 2'd3 : c.load ? 2'd1 : c.en ? 2'd2 : 2'd0;
      cg_lf.sample();
    end
    m_state = nxt;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: clocks_checked=%0d matched=%0d mismatched=%0d resets=%0d loads=%0d steps=%0d period_ok=%0d period_bad=%0d cg_lf=%0.1f%% cg_seed=%0.1f%% cg_rst=%0.1f%% cg_period=%0.1f%%",
              n_chk, n_ok, n_bad, n_rst, n_load, n_step, n_period_ok, n_period_bad,
              cg_lf.get_inst_coverage(), cg_seed.get_inst_coverage(), cg_rst.get_inst_coverage(), cg_period.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
