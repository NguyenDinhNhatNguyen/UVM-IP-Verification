// Directed: every mode and every shift amount on five patterns (back to back), zero data, gaps with garbage operands.
// Then random operations with random valid density.
class bs_demo_seq extends uvm_sequence #(bs_tlm);

  `uvm_object_utils(bs_demo_seq)

  int unsigned num_rand = 400;

  function new(string name = "bs_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit v, bit [1:0] m, bit [4:0] a, bit [31:0] d);
    bs_tlm t = bs_tlm::type_id::create("t");
    start_item(t);
    t.valid = v; t.mode = m; t.amt = a; t.data = d;
    finish_item(t);
  endtask

  task idle(int unsigned n);
    repeat (n) cyc(0, $urandom, $urandom, $urandom);   // invalid clocks carry garbage operands
  endtask

  task body;
    bit [31:0] pat[5] = '{32'h80000001, 32'hFFFFFFFF, 32'h00000001, 32'h80000000, 32'h12345678};
    int unsigned dens[2] = '{50, 90};

    idle(4);
    // U1: every mode, every amount, five patterns
    for (int m = 0; m < 4; m++) begin
      foreach (pat[i]) for (int a = 0; a < 32; a++) cyc(1, m, a, pat[i]);
      idle(3);
    end
    // U2: zero data
    for (int m = 0; m < 4; m++) begin cyc(1, m, 0, 0); cyc(1, m, 31, 0); end
    idle(2);
    // U3: single operations separated by idle clocks
    for (int m = 0; m < 4; m++) begin cyc(1, m, $urandom, $urandom); idle(1 + (m % 3)); end
    // U4: random operations, two valid densities
    foreach (dens[ph])
      repeat (num_rand / 2) begin
        if ($urandom_range(99) < dens[ph]) cyc(1, $urandom, $urandom, $urandom);
        else                               cyc(0, $urandom, $urandom, $urandom);
      end
    idle(6);
  endtask

endclass
