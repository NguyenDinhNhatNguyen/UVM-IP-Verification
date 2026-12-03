// Reference model: a pure function of the operands (written from the table in docs/spec.md, with 16 bit
// arithmetic instead of the 9 bit sums of the RTL) and a 2 clock delay line for the expected output.
class al_sb extends uvm_scoreboard;

  `uvm_component_utils(al_sb)

  uvm_analysis_imp #(al_cycle, al_sb) cyc_imp;

  typedef struct {
    bit       valid;
    bit [2:0] op;
    bit [7:0] a, b, res;
    bit       z, c, v;
  } exp_t;

  exp_t        h0, h1;          // expected output of the next clock and of the clock after
  bit          started;
  int unsigned n_op, n_ok, n_bad;

  // coverage variables
  bit [2:0]    c_op;
  bit          c_zero, c_carry, c_ovf;

  covergroup cg_alu;
    cp_op:    coverpoint c_op    { bins op[] = {[0:7]}; }
    cp_zero:  coverpoint c_zero  { bins no = {0}; bins yes = {1}; }
    cp_carry: coverpoint c_carry { bins no = {0}; bins yes = {1}; }
    cp_ovf:   coverpoint c_ovf   { bins no = {0}; bins yes = {1}; }
    cx_op_zero:  cross cp_op, cp_zero;
    cx_op_carry: cross cp_op, cp_carry {
      ignore_bins no_carry_ops = binsof(cp_op) intersect {2, 3, 4, 7} && binsof(cp_carry) intersect {1};
    }
    cx_op_ovf: cross cp_op, cp_ovf {
      ignore_bins no_ovf_ops = binsof(cp_op) intersect {2, 3, 4, 5, 6, 7} && binsof(cp_ovf) intersect {1};
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_alu  = new;
  endfunction

  // reference function
  function exp_t calc(bit [2:0] op, bit [7:0] a, bit [7:0] b);
    exp_t e;
    bit [15:0] wa, wb, w;
    int        s;
    e.valid = 1; e.op = op; e.a = a; e.b = b;
    e.res = 0; e.c = 0; e.v = 0;
    wa = {8'h00, a}; wb = {8'h00, b};
    s = b[2:0];
    case (op)
      0: begin
           w = wa + wb;  e.res = w[7:0];  e.c = w[8];
           e.v = (int'($signed(a)) + int'($signed(b))) != int'($signed(e.res));
         end
      1: begin
           w = wa - wb;  e.res = w[7:0];  e.c = (a < b);
           e.v = (int'($signed(a)) - int'($signed(b))) != int'($signed(e.res));
         end
      2: e.res = a & b;
      3: e.res = a | b;
      4: e.res = a ^ b;
      5: begin w = wa << s;  e.res = w[7:0];  e.c = (s == 0) ? 1'b0 : w[8]; end
      6: begin e.res = a >> s;  e.c = (s == 0) ? 1'b0 : ((wa >> (s - 1)) & 16'h1); end
      7: e.res = ($signed(a) < $signed(b)) ? 8'h01 : 8'h00;
    endcase
    e.z = (e.res == 8'h00);
    return e;
  endfunction

  function void write(al_cycle c);
    exp_t e, nw;

    if (c.rst) begin
      h0.valid = 0; h1.valid = 0; started = 1;
      return;
    end
    if (!started) return;

    // output of this clock belongs to the operation accepted 2 clocks ago
    e = h1;
    if (c.out_valid !== e.valid) begin
      `uvm_error(get_name(), $sformatf("out_valid: EXPECTED %0b ACTUAL %0b", e.valid, c.out_valid))
    end else if (e.valid) begin
      n_op++;
      if (c.result === e.res && c.zero === e.z && c.carry === e.c && c.ovf === e.v) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("RESULT #%0d op=%0d a=0x%02h b=0x%02h: EXPECTED res=0x%02h z=%0b c=%0b v=%0b  ACTUAL res=0x%02h z=%0b c=%0b v=%0b  MATCHED",
                  n_op, e.op, e.a, e.b, e.res, e.z, e.c, e.v, c.result, c.zero, c.carry, c.ovf), UVM_NONE)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("RESULT #%0d op=%0d a=0x%02h b=0x%02h: EXPECTED res=0x%02h z=%0b c=%0b v=%0b  ACTUAL res=0x%02h z=%0b c=%0b v=%0b  MISMATCHED",
                   n_op, e.op, e.a, e.b, e.res, e.z, e.c, e.v, c.result, c.zero, c.carry, c.ovf))
      end
      c_op = e.op; c_zero = e.z; c_carry = e.c; c_ovf = e.v;
      cg_alu.sample();
    end

    // delay line
    h1 = h0;
    if (c.in_valid) nw = calc(c.op, c.a, c.b);
    else            nw.valid = 0;
    h0 = nw;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: results=%0d matched=%0d mismatched=%0d cg_alu=%0.1f%%",
              n_op, n_ok, n_bad, cg_alu.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
