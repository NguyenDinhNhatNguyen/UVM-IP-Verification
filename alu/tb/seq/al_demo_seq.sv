// Directed: every operation on corner operands (back to back), shift amounts, gaps with garbage operands.
// Then random operations with random valid density.
class al_demo_seq extends uvm_sequence #(al_tlm);

  `uvm_object_utils(al_demo_seq)

  int unsigned num_rand = 400;

  function new(string name = "al_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit v, bit [2:0] o, bit [7:0] a, bit [7:0] b);
    al_tlm t = al_tlm::type_id::create("t");
    start_item(t);
    t.valid = v; t.op = o; t.a = a; t.b = b;
    finish_item(t);
  endtask

  task idle(int unsigned n);
    repeat (n) cyc(0, $urandom, $urandom, $urandom);   // invalid clocks carry garbage operands
  endtask

  task body;
    bit [7:0] corner[5] = '{8'h00, 8'h01, 8'h7F, 8'h80, 8'hFF};
    int unsigned dens[2] = '{50, 90};

    idle(4);
    // U2, U4, U5, U6: every operation on corner operands, back to back
    for (int o = 0; o < 8; o++) begin
      foreach (corner[i]) foreach (corner[j]) cyc(1, o, corner[i], corner[j]);
      idle(3);                                          // U7
    end
    // U3: shift amounts 0 to 7
    for (int o = 5; o <= 6; o++) begin
      for (int s = 0; s < 8; s++) cyc(1, o, 8'hA5, s);
      for (int s = 0; s < 8; s++) cyc(1, o, 8'h81, s);
      idle(2);
    end
    // U1: single operations separated by idle clocks
    for (int o = 0; o < 8; o++) begin cyc(1, o, $urandom, $urandom); idle(1 + (o % 3)); end
    // U8: random operations, two valid densities
    foreach (dens[ph])
      repeat (num_rand / 2) begin
        if ($urandom_range(99) < dens[ph]) cyc(1, $urandom, $urandom, $urandom);
        else                               cyc(0, $urandom, $urandom, $urandom);
      end
    idle(6);
  endtask

endclass
