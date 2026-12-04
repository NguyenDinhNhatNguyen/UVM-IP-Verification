// Directed: encode and decode of corner patterns, every single bit error (all 39 indexes), every pair of bit errors,
// gaps with garbage operands. Then random operations with 0, 1 or 2 bit errors and random valid density.
class ec_demo_seq extends uvm_sequence #(ec_tlm);

  `uvm_object_utils(ec_demo_seq)

  int unsigned num_rand = 400;

  function new(string name = "ec_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit v, bit o, bit [31:0] d, bit [38:0] c);
    ec_tlm t = ec_tlm::type_id::create("t");
    start_item(t);
    t.valid = v; t.op = o; t.data = d; t.code = c;
    finish_item(t);
  endtask

  task enc(bit [31:0] d);  cyc(1, 0, d, $urandom);  endtask
  task dec(bit [38:0] c);  cyc(1, 1, $urandom, c);  endtask

  task idle(int unsigned n);
    repeat (n) cyc(0, $urandom, $urandom, {$urandom, $urandom});   // invalid clocks carry garbage operands
  endtask

  // codeword of d with the bits a and b flipped (a = b means no flip of b, a >= 39 means no flip of a)
  function bit [38:0] flip(bit [31:0] d, int a, int b);
    bit [38:0] c = ec_ref::encode(d);
    if (a >= 0 && a < 39) c[a] = ~c[a];
    if (b >= 0 && b < 39 && b != a) c[b] = ~c[b];
    return c;
  endfunction

  task body;
    bit [31:0]   pat[3] = '{32'h00000000, 32'hFFFFFFFF, 32'hA5C3_5A3C};
    bit [31:0]   dd;
    int unsigned dens[2] = '{50, 90};
    int unsigned n, a, b;

    idle(4);
    // U1: encode of corner and walking patterns
    foreach (pat[i]) enc(pat[i]);
    for (int k = 0; k < 32; k++) enc(32'h1 << k);
    idle(2);
    // U2: decode without error
    foreach (pat[i]) dec(flip(pat[i], -1, -1));
    for (int k = 0; k < 32; k++) dec(flip(32'h1 << k, -1, -1));
    idle(2);
    // U3: every single bit flip, all 39 indexes, three patterns
    foreach (pat[i]) for (int p = 0; p < 39; p++) dec(flip(pat[i], p, -1));
    idle(2);
    // U4: every pair of flipped bits
    for (int p = 0; p < 39; p++) for (int q = p + 1; q < 39; q++) dec(flip(32'h5A5A_C3C3, p, q));
    idle(2);
    // U5: single operations separated by idle clocks
    for (int m = 0; m < 4; m++) begin
      if (m[0]) dec(flip($urandom, $urandom_range(38), -1)); else enc($urandom);
      idle(1 + (m % 3));
    end
    // U6: random operations, two valid densities
    foreach (dens[ph])
      repeat (num_rand / 2) begin
        if ($urandom_range(99) < dens[ph]) begin
          dd = $urandom;
          n  = $urandom_range(3);
          a  = $urandom_range(38);
          b  = $urandom_range(38);
          if ($urandom_range(2) == 0) enc(dd);
          else if (n == 0)            dec(flip(dd, -1, -1));
          else if (n == 1)            dec(flip(dd, a, -1));
          else if (n == 2 && a != b)  dec(flip(dd, a, b));
          else                        dec(flip(dd, -1, -1));
        end else cyc(0, $urandom, $urandom, {$urandom, $urandom});
      end
    idle(6);
  endtask

endclass
