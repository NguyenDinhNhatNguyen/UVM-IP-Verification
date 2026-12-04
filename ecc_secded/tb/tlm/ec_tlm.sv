// Stimulus for one clock: in_valid, op and the operands (valid = 0 is an idle clock with garbage operands)
class ec_tlm extends uvm_sequence_item;

  `uvm_object_utils(ec_tlm)

  bit          valid;
  bit          op;            // 0 encode, 1 decode
  bit [31:0]   data;
  bit [38:0]   code;

  function new(string name = "ec_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("valid=%0b op=%0s data=0x%08h code=0x%010h", valid, op ? "DEC" : "ENC", data, code);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class ec_cycle extends uvm_object;

  `uvm_object_utils(ec_cycle)

  bit          rst;
  bit          in_valid;
  bit          op;
  bit [31:0]   data;
  bit [38:0]   code;
  bit          out_valid;
  bit [38:0]   out_code;
  bit [31:0]   out_data;
  bit          sec;
  bit          ded;
  bit [5:0]    pos;

  function new(string name = "ec_cycle");
    super.new(name);
  endfunction

endclass

// Reference model (written from docs/spec.md: a table of the data positions and parity masks). Used by the
// scoreboard to check the DUT and by the sequence to build codewords.
class ec_ref;

  // position in the codeword of data bit k
  static function int dpos(int k);
    int t[32] = '{3,5,6,7, 9,10,11,12,13,14,15, 17,18,19,20,21,22,23,24,25,26,27,28,29,30,31, 33,34,35,36,37,38};
    return t[k];
  endfunction

  static function bit [38:0] encode(bit [31:0] d);
    bit [38:0] c = '0;
    for (int k = 0; k < 32; k++) c[dpos(k)] = d[k];
    for (int j = 0; j < 6; j++) begin
      bit [38:0] m = '0;
      for (int p = 1; p <= 38; p++) if (p & (1 << j)) m[p] = 1'b1;
      c[1 << j] = ^(c & m);   // the check bit is 0 in c so far
    end
    c[0] = ^c[38:1];
    return c;
  endfunction

  // result of a decode: {data, sec, ded, pos}
  typedef struct { bit [31:0] data; bit sec; bit ded; bit [5:0] pos; } dec_t;

  static function dec_t decode(bit [38:0] c);
    dec_t r;
    bit [5:0] s;
    bit       par = ^c;
    bit [38:0] f = c;
    for (int j = 0; j < 6; j++) begin
      bit [38:0] m = '0;
      for (int p = 1; p <= 38; p++) if (p & (1 << j)) m[p] = 1'b1;
      s[j] = ^(c & m);
    end
    r.sec = 0; r.ded = 0; r.pos = 0;
    if (par) begin
      if (s <= 38) begin r.sec = 1; r.pos = s; f[s] = ~f[s]; end
      else r.ded = 1;
    end else if (s != 0) r.ded = 1;
    for (int k = 0; k < 32; k++) r.data[k] = f[dpos(k)];
    return r;
  endfunction

endclass
