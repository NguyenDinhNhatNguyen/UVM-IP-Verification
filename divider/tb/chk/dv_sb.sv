// Reference model of the divider, one step per clock (state before the clock edge), written from the rules of
// docs/spec.md. The result is computed with the SystemVerilog operators / and %, not with the shift-subtract loop of the RTL.
class dv_sb extends uvm_scoreboard;

  `uvm_component_utils(dv_sb)

  uvm_analysis_imp #(dv_cycle, dv_sb) cyc_imp;

  // model state
  bit          known, m_busy, m_done, m_div0;
  int unsigned m_left;
  bit [15:0]   m_a, m_b, m_q, m_r;

  int unsigned n_chk, n_ok, n_bad, n_rst, n_div, n_div0, n_ign, n_res, n_res_bad;

  // coverage variables
  bit [2:0]    c_kind, c_edge;
  bit          c_ign, c_rbusy, c_b2b;

  covergroup cg_div;
    cp_kind: coverpoint c_kind { bins lt = {0}; bins eq = {1}; bins gt = {2}; bins by_zero = {3}; }
    cp_edge: coverpoint c_edge { bins a_zero = {0}; bins b_one = {1}; bins a_max = {2}; bins b_max = {3}; bins other = {4}; }
  endgroup

  covergroup cg_busy_start;
    cp_ign: coverpoint c_ign { bins start_while_busy = {1}; }
  endgroup

  covergroup cg_rst_busy;
    cp_rb: coverpoint c_rbusy { bins reset_while_busy = {1}; }
  endgroup

  covergroup cg_b2b;
    cp_b2b: coverpoint c_b2b { bins start_in_done_clock = {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp      = new("cyc_imp", this);
    cg_div       = new;
    cg_busy_start = new;
    cg_rst_busy  = new;
    cg_b2b       = new;
  endfunction

  function void write(dv_cycle c);
    bit ev;

    if (known) begin
      n_chk++;
      ev = c.start || c.rst || m_done || (n_chk <= 100);
      if (c.busy === m_busy && c.done === m_done) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("CLOCK #%0d rst=%0b start=%0b a=%0d b=%0d: EXPECTED busy=%0b done=%0b ACTUAL busy=%0b done=%0b MATCHED",
                  n_chk, c.rst, c.start, c.a, c.b, m_busy, m_done, c.busy, c.done), ev ? UVM_NONE : UVM_HIGH)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("CLOCK #%0d rst=%0b start=%0b a=%0d b=%0d: EXPECTED busy=%0b done=%0b ACTUAL busy=%0b done=%0b MISMATCHED",
                   n_chk, c.rst, c.start, c.a, c.b, m_busy, m_done, c.busy, c.done))
      end
      if (m_done) begin
        n_res++;
        if (c.q === m_q && c.r === m_r && c.div0 === m_div0) begin
          `uvm_info(get_name(), $sformatf("RESULT #%0d: EXPECTED q=%0d r=%0d div0=%0b ACTUAL q=%0d r=%0d div0=%0b MATCHED",
                    n_res, m_q, m_r, m_div0, c.q, c.r, c.div0), UVM_NONE)
        end else begin
          n_res_bad++;
          `uvm_error(get_name(), $sformatf("RESULT #%0d: EXPECTED q=%0d r=%0d div0=%0b ACTUAL q=%0d r=%0d div0=%0b MISMATCHED",
                     n_res, m_q, m_r, m_div0, c.q, c.r, c.div0))
        end
      end
    end

    // next state of the model
    if (c.rst) begin
      if (known && m_busy) begin c_rbusy = 1; cg_rst_busy.sample(); end
      known = 1; n_rst++;
      m_busy = 0; m_done = 0; m_left = 0;
    end
    else if (known) begin
      bit was_done = m_done;
      m_done = 0;
      if (m_busy) begin
        if (c.start) begin n_ign++; c_ign = 1; cg_busy_start.sample(); end
        m_left--;
        if (m_left == 0) begin
          m_busy = 0; m_done = 1;
          m_q = m_a / m_b; m_r = m_a % m_b;
        end
      end
      else if (c.start) begin
        n_div++;
        m_a = c.a; m_b = c.b;
        if (was_done) begin c_b2b = 1; cg_b2b.sample(); end
        c_kind = (c.b == 0) ? 3'd3 : (c.a < c.b) ? 3'd0 : (c.a == c.b) ? 3'd1 : 3'd2;
        c_edge = (c.a == 0) ? 3'd0 : (c.b == 1) ? 3'd1 : (c.a == 16'hFFFF) ? 3'd2 : (c.b == 16'hFFFF) ? 3'd3 : 3'd4;
        cg_div.sample();
        if (c.b == 0) begin
          n_div0++;
          m_done = 1; m_q = 16'hFFFF; m_r = c.a; m_div0 = 1;
        end else begin
          m_busy = 1; m_left = 16; m_div0 = 0;
        end
      end
    end
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: clocks_checked=%0d matched=%0d mismatched=%0d resets=%0d starts=%0d by_zero=%0d ignored_starts=%0d results=%0d result_mismatched=%0d cg_div=%0.1f%% cg_busy_start=%0.1f%% cg_rst_busy=%0.1f%% cg_b2b=%0.1f%%",
              n_chk, n_ok, n_bad, n_rst, n_div, n_div0, n_ign, n_res, n_res_bad,
              cg_div.get_inst_coverage(), cg_busy_start.get_inst_coverage(), cg_rst_busy.get_inst_coverage(), cg_b2b.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
