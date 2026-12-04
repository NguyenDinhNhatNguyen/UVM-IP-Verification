// Reference model: a pure function of the operands (written from the table in docs/spec.md, with the 64 bit word
// {data, data} instead of the five shifter stages of the RTL) and a 1 clock delay for the expected output.
class bs_sb extends uvm_scoreboard;

  `uvm_component_utils(bs_sb)

  uvm_analysis_imp #(bs_cycle, bs_sb) cyc_imp;

  typedef struct {
    bit        valid;
    bit [1:0]  mode;
    bit [4:0]  amt;
    bit [31:0] data, res;
    bit        z;
  } exp_t;

  exp_t        h0;              // expected output of the next clock
  bit          started;
  int unsigned n_op, n_ok, n_bad;

  // coverage variables
  bit [1:0]    c_mode;
  bit [4:0]    c_amt;
  bit          c_zero;

  covergroup cg_bs;
    cp_mode: coverpoint c_mode { bins mode[] = {[0:3]}; }
    cp_amt:  coverpoint c_amt  { bins a0 = {0}; bins a1 = {1}; bins a2_15 = {[2:15]}; bins a16 = {16}; bins a17_30 = {[17:30]}; bins a31 = {31}; }
    cp_zero: coverpoint c_zero { bins no = {0}; bins yes = {1}; }
    cx_mode_amt:  cross cp_mode, cp_amt;
    cx_mode_zero: cross cp_mode, cp_zero;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_bs   = new;
  endfunction

  // reference function
  function exp_t calc(bit [1:0] mode, bit [4:0] amt, bit [31:0] data);
    exp_t      e;
    bit [63:0] w;
    e.valid = 1; e.mode = mode; e.amt = amt; e.data = data;
    case (mode)
      0: e.res = data << amt;
      1: e.res = data >> amt;
      2: e.res = $signed(data) >>> amt;
      3: begin w = {data, data}; w = w << amt; e.res = w[63:32]; end
    endcase
    e.z = (e.res == 32'h0);
    return e;
  endfunction

  function void write(bs_cycle c);
    exp_t e, nw;

    if (c.rst) begin
      h0.valid = 0; started = 1;
      return;
    end
    if (!started) return;

    // output of this clock belongs to the operation accepted 1 clock ago
    e = h0;
    if (c.out_valid !== e.valid) begin
      `uvm_error(get_name(), $sformatf("out_valid: EXPECTED %0b ACTUAL %0b", e.valid, c.out_valid))
    end else if (e.valid) begin
      n_op++;
      if (c.result === e.res && c.zero === e.z) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("RESULT #%0d mode=%0d amt=%0d data=0x%08h: EXPECTED res=0x%08h z=%0b  ACTUAL res=0x%08h z=%0b  MATCHED",
                  n_op, e.mode, e.amt, e.data, e.res, e.z, c.result, c.zero), UVM_NONE)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("RESULT #%0d mode=%0d amt=%0d data=0x%08h: EXPECTED res=0x%08h z=%0b  ACTUAL res=0x%08h z=%0b  MISMATCHED",
                   n_op, e.mode, e.amt, e.data, e.res, e.z, c.result, c.zero))
      end
      c_mode = e.mode; c_amt = e.amt; c_zero = e.z;
      cg_bs.sample();
    end

    // delay
    if (c.in_valid) nw = calc(c.mode, c.amt, c.data);
    else            nw.valid = 0;
    h0 = nw;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: results=%0d matched=%0d mismatched=%0d cg_bs=%0.1f%%",
              n_op, n_ok, n_bad, cg_bs.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
