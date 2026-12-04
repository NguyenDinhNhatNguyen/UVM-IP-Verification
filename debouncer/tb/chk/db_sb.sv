// Reference model of the debouncer, one step per clock (state before the clock edge), written from the rules of
// docs/spec.md: din delayed by 2 clocks, and a run counter of the clocks where that value differs from dout.
class db_sb extends uvm_scoreboard;

  `uvm_component_utils(db_sb)

  localparam int unsigned N = 8;

  uvm_analysis_imp #(db_cycle, db_sb) cyc_imp;

  bit          known, m_dout, m_rise, m_fall, d1, d2;
  int unsigned m_run;
  int unsigned n_chk, n_ok, n_bad, n_rst, n_rise, n_fall, n_filt;

  // coverage variables
  bit [1:0]    c_filt;
  bit          c_dir, c_rb;

  covergroup cg_filt;
    cp_len: coverpoint c_filt { bins len1 = {0}; bins len2_6 = {1}; bins len7 = {2}; }
    cp_dir: coverpoint c_dir  { bins towards_1 = {1}; bins towards_0 = {0}; }
    cx: cross cp_len, cp_dir;
  endgroup

  covergroup cg_acc;
    cp_dir: coverpoint c_dir { bins rise = {1}; bins fall = {0}; }
  endgroup

  covergroup cg_rst;
    cp_rb: coverpoint c_rb { bins reset_while_counting = {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp  = new("cyc_imp", this);
    cg_filt  = new;
    cg_acc   = new;
    cg_rst   = new;
  endfunction

  function void write(db_cycle c);
    bit ev;

    if (known) begin
      n_chk++;
      ev = m_rise || m_fall || c.rst || (n_chk <= 100) || (c.dout !== m_dout);
      if (c.dout === m_dout && c.rise === m_rise && c.fall === m_fall) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("CLOCK #%0d rst=%0b din=%0b: EXPECTED dout=%0b rise=%0b fall=%0b ACTUAL dout=%0b rise=%0b fall=%0b MATCHED",
                  n_chk, c.rst, c.din, m_dout, m_rise, m_fall, c.dout, c.rise, c.fall), ev ? UVM_NONE : UVM_HIGH)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("CLOCK #%0d rst=%0b din=%0b: EXPECTED dout=%0b rise=%0b fall=%0b ACTUAL dout=%0b rise=%0b fall=%0b MISMATCHED",
                   n_chk, c.rst, c.din, m_dout, m_rise, m_fall, c.dout, c.rise, c.fall))
      end
    end

    // next state of the model
    if (c.rst) begin
      if (known && m_run > 0) begin c_rb = 1; cg_rst.sample(); end
      known = 1; n_rst++;
      m_dout = 0; m_rise = 0; m_fall = 0; m_run = 0; d1 = 0; d2 = 0;
    end
    else if (known) begin
      m_rise = 0; m_fall = 0;
      if (d2 == m_dout) begin
        if (m_run > 0) begin
          n_filt++;
          c_filt = (m_run == 1) ? 2'd0 : (m_run < N - 1) ? 2'd1 : 2'd2;
          c_dir  = d2 ? 1'b0 : 1'b1;      // the change that was pending
          cg_filt.sample();
        end
        m_run = 0;
      end else begin
        m_run++;
        if (m_run == N) begin
          m_dout = d2; m_rise = d2; m_fall = !d2; m_run = 0;
          c_dir = d2; cg_acc.sample();
          if (d2) n_rise++; else n_fall++;
        end
      end
      d2 = d1; d1 = c.din;
    end
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: clocks_checked=%0d matched=%0d mismatched=%0d resets=%0d rises=%0d falls=%0d filtered=%0d cg_filt=%0.1f%% cg_acc=%0.1f%% cg_rst=%0.1f%%",
              n_chk, n_ok, n_bad, n_rst, n_rise, n_fall, n_filt,
              cg_filt.get_inst_coverage(), cg_acc.get_inst_coverage(), cg_rst.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
