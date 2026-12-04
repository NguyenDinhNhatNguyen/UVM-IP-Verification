// Reference model: the product of the sign extended operands in a 64 bit variable (a different path from the RTL,
// which multiplies 16 bit signed values), and a 3 clock delay for the expected output.
class mu_sb extends uvm_scoreboard;

  `uvm_component_utils(mu_sb)

  uvm_analysis_imp #(mu_cycle, mu_sb) cyc_imp;

  typedef struct {
    bit               valid;
    bit signed [15:0] a, b;
    bit signed [31:0] res;
  } exp_t;

  exp_t        h[3];            // h[2] is the expected output of this clock
  bit          started;
  int unsigned n_op, n_ok, n_bad;

  // coverage variables
  bit [2:0]    c_a, c_b;
  bit [1:0]    c_sign;

  function bit [2:0] cls(bit signed [15:0] v);
    return (v == 0) ? 0 : (v == 1) ? 1 : (v == -1) ? 2 : (v == -32768) ? 3 : (v == 32767) ? 4 : 5;
  endfunction

  covergroup cg_mu;
    cp_a: coverpoint c_a { bins zero = {0}; bins one = {1}; bins minus1 = {2}; bins min = {3}; bins max = {4}; bins other = {5}; }
    cp_b: coverpoint c_b { bins zero = {0}; bins one = {1}; bins minus1 = {2}; bins min = {3}; bins max = {4}; bins other = {5}; }
    cp_sign: coverpoint c_sign { bins neg = {0}; bins zero = {1}; bins pos = {2}; }
    cx_ab: cross cp_a, cp_b;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_mu   = new;
  endfunction

  function exp_t calc(bit signed [15:0] a, bit signed [15:0] b);
    exp_t        e;
    longint      w;
    e.valid = 1; e.a = a; e.b = b;
    w = longint'(a) * longint'(b);
    e.res = w[31:0];
    return e;
  endfunction

  function void write(mu_cycle c);
    exp_t e, nw;

    if (c.rst) begin
      foreach (h[i]) h[i].valid = 0;
      started = 1;
      return;
    end
    if (!started) return;

    // output of this clock belongs to the operation accepted 3 clocks ago
    e = h[2];
    if (c.out_valid !== e.valid) begin
      `uvm_error(get_name(), $sformatf("out_valid: EXPECTED %0b ACTUAL %0b", e.valid, c.out_valid))
    end else if (e.valid) begin
      n_op++;
      if (c.p === e.res) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("RESULT #%0d a=%0d b=%0d: EXPECTED p=%0d ACTUAL p=%0d MATCHED", n_op, e.a, e.b, e.res, c.p), UVM_NONE)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("RESULT #%0d a=%0d b=%0d: EXPECTED p=%0d ACTUAL p=%0d MISMATCHED", n_op, e.a, e.b, e.res, c.p))
      end
      c_a = cls(e.a); c_b = cls(e.b);
      c_sign = (e.res < 0) ? 2'd0 : (e.res == 0) ? 2'd1 : 2'd2;
      cg_mu.sample();
    end

    // delay line
    if (c.in_valid) nw = calc(c.a, c.b);
    else            nw.valid = 0;
    h[2] = h[1]; h[1] = h[0]; h[0] = nw;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: results=%0d matched=%0d mismatched=%0d cg_mu=%0.1f%%",
              n_op, n_ok, n_bad, cg_mu.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
