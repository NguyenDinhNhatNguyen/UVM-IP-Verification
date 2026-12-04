// Directed: all pairs of edge values (back to back), signs, single operations with gaps carrying garbage operands.
// Then random operations with random valid density.
class mu_demo_seq extends uvm_sequence #(mu_tlm);

  `uvm_object_utils(mu_demo_seq)

  int unsigned num_rand = 400;

  function new(string name = "mu_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit v, bit signed [15:0] a, bit signed [15:0] b);
    mu_tlm t = mu_tlm::type_id::create("t");
    start_item(t);
    t.valid = v; t.a = a; t.b = b;
    finish_item(t);
  endtask

  task idle(int unsigned n);
    repeat (n) cyc(0, $urandom, $urandom);   // invalid clocks carry garbage operands
  endtask

  task body;
    bit signed [15:0] e[6] = '{16'sd0, 16'sd1, -16'sd1, -16'sd32768, 16'sd32767, 16'sd1234};
    int unsigned dens[2] = '{50, 90};

    idle(4);
    // U1: all pairs of edge values, back to back
    foreach (e[i]) foreach (e[j]) cyc(1, e[i], e[j]);
    idle(4);
    // U2: signs: positive and negative operands in all four combinations
    cyc(1, 7, 9); cyc(1, -7, 9); cyc(1, 7, -9); cyc(1, -7, -9);
    cyc(1, -300, -300); cyc(1, 200, -200); cyc(1, -32768, -32768); cyc(1, 32767, -32768);
    idle(3);
    // U3: single operations separated by idle clocks
    for (int k = 0; k < 6; k++) begin cyc(1, $urandom, $urandom); idle(1 + (k % 4)); end
    // U4: random operations, two valid densities
    foreach (dens[ph])
      repeat (num_rand / 2) begin
        if ($urandom_range(99) < dens[ph]) cyc(1, $urandom, $urandom);
        else                               cyc(0, $urandom, $urandom);
      end
    idle(6);
  endtask

endclass
