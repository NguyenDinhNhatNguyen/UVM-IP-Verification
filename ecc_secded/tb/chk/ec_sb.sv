// Reference model: a pure function of the operands (ec_ref in tb/tlm, written from docs/spec.md) and a 1 clock
// delay for the expected output.
class ec_sb extends uvm_scoreboard;

  `uvm_component_utils(ec_sb)

  uvm_analysis_imp #(ec_cycle, ec_sb) cyc_imp;

  typedef struct {
    bit            valid;
    bit            op;
    bit [31:0]     data;
    bit [38:0]     code;
    bit [38:0]     exp_code;
    ec_ref::dec_t  dec;
  } exp_t;

  exp_t        h0;              // expected output of the next clock
  bit          started;
  int unsigned n_op, n_ok, n_bad, n_enc, n_single, n_double;

  // coverage variables
  int unsigned c_kind;          // 0 encode, 1 decode without error, 2 decode single, 3 decode double
  int unsigned c_pos;
  int unsigned c_dclass;        // 0 zero, 1 all ones, 2 other

  covergroup cg_ec;
    cp_kind:  coverpoint c_kind  { bins enc = {0}; bins dec_none = {1}; bins dec_single = {2}; bins dec_double = {3}; }
    cp_pos:   coverpoint c_pos   { bins pos[] = {[0:38]}; }
    cp_dcls:  coverpoint c_dclass { bins zero = {0}; bins ones = {1}; bins other = {2}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_ec   = new;
  endfunction

  function void write(ec_cycle c);
    exp_t e, nw;
    bit   ok;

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
      if (!e.op) begin
        n_enc++;
        ok = (c.out_code === e.exp_code);
        if (ok) begin
          n_ok++;
          `uvm_info(get_name(), $sformatf("RESULT #%0d ENC data=0x%08h: EXPECTED code=0x%010h  ACTUAL code=0x%010h  MATCHED",
                    n_op, e.data, e.exp_code, c.out_code), UVM_NONE)
        end else begin
          n_bad++;
          `uvm_error(get_name(), $sformatf("RESULT #%0d ENC data=0x%08h: EXPECTED code=0x%010h  ACTUAL code=0x%010h  MISMATCHED",
                     n_op, e.data, e.exp_code, c.out_code))
        end
        c_kind = 0; c_pos = 0;
        c_dclass = (e.data == 0) ? 0 : (e.data == 32'hFFFFFFFF) ? 1 : 2;
      end else begin
        // out_data is not specified after a double error
        ok = (c.sec === e.dec.sec) && (c.ded === e.dec.ded) && (c.pos === e.dec.pos) &&
             (e.dec.ded || c.out_data === e.dec.data);
        if (ok) begin
          n_ok++;
          `uvm_info(get_name(), $sformatf("RESULT #%0d DEC code=0x%010h: EXPECTED data=0x%08h sec=%0b ded=%0b pos=%0d  ACTUAL data=0x%08h sec=%0b ded=%0b pos=%0d  MATCHED",
                    n_op, e.code, e.dec.data, e.dec.sec, e.dec.ded, e.dec.pos, c.out_data, c.sec, c.ded, c.pos), UVM_NONE)
        end else begin
          n_bad++;
          `uvm_error(get_name(), $sformatf("RESULT #%0d DEC code=0x%010h: EXPECTED data=0x%08h sec=%0b ded=%0b pos=%0d  ACTUAL data=0x%08h sec=%0b ded=%0b pos=%0d  MISMATCHED",
                     n_op, e.code, e.dec.data, e.dec.sec, e.dec.ded, e.dec.pos, c.out_data, c.sec, c.ded, c.pos))
        end
        c_kind = e.dec.ded ? 3 : e.dec.sec ? 2 : 1;
        c_pos  = e.dec.pos;
        if (e.dec.sec) n_single++;
        if (e.dec.ded) n_double++;
        c_dclass = 2;
      end
      cg_ec.sample();
    end

    // delay
    nw.valid = c.in_valid;
    if (c.in_valid) begin
      nw.op = c.op; nw.data = c.data; nw.code = c.code;
      if (!c.op) nw.exp_code = ec_ref::encode(c.data);
      else       nw.dec = ec_ref::decode(c.code);
    end
    h0 = nw;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: results=%0d matched=%0d mismatched=%0d encodes=%0d single_errors=%0d double_errors=%0d cg_ec=%0.1f%%",
              n_op, n_ok, n_bad, n_enc, n_single, n_double, cg_ec.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
