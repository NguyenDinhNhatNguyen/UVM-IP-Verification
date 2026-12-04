// Directed tests for the rules of docs/spec.md (presses, glitches of every width, bounces, reset while counting),
// then random segments of constant din with random length.
class db_demo_seq extends uvm_sequence #(db_tlm);

  `uvm_object_utils(db_demo_seq)

  int unsigned num_rand = 300;

  function new(string name = "db_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit d);
    db_tlm t = db_tlm::type_id::create("t");
    start_item(t);
    t.reset = 0; t.din = d;
    finish_item(t);
  endtask

  task do_rst();
    db_tlm t = db_tlm::type_id::create("t");
    start_item(t);
    t.reset = 1;
    finish_item(t);
  endtask

  task hold(bit d, int unsigned n);
    repeat (n) cyc(d);
  endtask

  task bounce(bit final_v, int unsigned n);
    repeat (n) cyc($urandom_range(1));
    hold(final_v, 30);
  endtask

  task body;
    hold(0, 20);
    // U1: a clean press and release
    hold(1, 30); hold(0, 30);
    // U2: high glitches of width 1 to 12 from a low level, each followed by 30 low clocks
    for (int w = 1; w <= 12; w++) begin hold(1, w); hold(0, 30); end
    // U3: low glitches of width 1 to 12 from a high level
    hold(1, 30);
    for (int w = 1; w <= 12; w++) begin hold(0, w); hold(1, 30); end
    hold(0, 30);
    // U4: bounces then a stable level
    bounce(1, 10); bounce(0, 10); bounce(1, 20); bounce(0, 20);
    // U5: reset while counting, and while high
    hold(1, 5); do_rst(); hold(0, 20);
    hold(1, 30); do_rst(); hold(1, 3); hold(0, 20);
    hold(1, 6); do_rst(); hold(1, 30); hold(0, 30);
    // U6: random segments
    repeat (num_rand) begin
      int unsigned r = $urandom_range(99), len;
      len = (r < 50) ? $urandom_range(1, 12) : (r < 85) ? $urandom_range(7, 10) : $urandom_range(10, 40);
      if ($urandom_range(99) < 2) do_rst();
      else                        hold($urandom_range(1), len);
    end
    hold(0, 30);
  endtask

endclass
