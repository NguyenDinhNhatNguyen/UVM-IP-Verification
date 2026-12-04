// Directed tests for the rules of docs/spec.md (every ratio 0 to 20, large ratios, writes in the middle of a phase,
// reset), then random writes. wr(d, n) writes the ratio and lets the divider run n clocks.
class cd_demo_seq extends uvm_sequence #(cd_tlm);

  `uvm_object_utils(cd_demo_seq)

  int unsigned num_rand = 200;

  function new(string name = "cd_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit we, bit [7:0] d);
    cd_tlm t = cd_tlm::type_id::create("t");
    start_item(t);
    t.reset = 0; t.we = we; t.div = d;
    finish_item(t);
  endtask

  task do_rst();
    cd_tlm t = cd_tlm::type_id::create("t");
    start_item(t);
    t.reset = 1;
    finish_item(t);
  endtask

  // idle clocks: cfg_div carries garbage, we = 0
  task run(int unsigned n);
    repeat (n) cyc(0, $urandom);
  endtask

  task wr(bit [7:0] d, int unsigned n);
    cyc(1, d);
    run(n);
  endtask

  task body;
    bit [7:0] big[6] = '{8'd33, 8'd64, 8'd127, 8'd128, 8'd200, 8'd255};

    run(20);
    // U1: reset value, ratio 2
    // U2: ratios 0 to 20, three periods each
    for (int d = 0; d <= 20; d++) wr(d, 4 * ((d < 2) ? 2 : d) + 8);
    // U3: large ratios
    foreach (big[i]) wr(big[i], 3 * big[i] + 6);
    // U4: writes in the middle of a phase, even and odd ratios
    wr(7, 4); wr(8, 5); wr(9, 3); wr(4, 1); wr(5, 0); wr(6, 0); wr(3, 11); wr(2, 7); wr(15, 20); wr(16, 9); wr(11, 30);
    // U5: reset in the middle of a run, then a ratio
    wr(13, 9); do_rst(); run(12);
    wr(10, 6); do_rst(); run(9); wr(7, 40);
    // U6: random writes
    repeat (num_rand) begin
      int unsigned r = $urandom_range(99), w;
      bit [7:0]    d;
      d = (r < 50) ? 8'($urandom_range(2, 16)) : (r < 60) ? 8'($urandom_range(0, 1)) : (r < 70) ? 8'($urandom_range(17, 40)) :
          (r < 75) ? 8'd255 : (r < 80) ? 8'($urandom_range(100, 255)) : 8'($urandom_range(2, 8));
      w = (($urandom_range(99)) < 25) ? $urandom_range(0, 3) : $urandom_range(1, 3 * ((d < 2) ? 2 : d) + 4);
      if ($urandom_range(99) < 3) begin do_rst(); run(w); end
      else                         wr(d, w);
    end
    run(30);
  endtask

endclass
