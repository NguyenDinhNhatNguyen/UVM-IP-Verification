// Directed tests for the rules of docs/spec.md (operand pairs, division by zero, ignored start, back to back,
// reset while busy), then random operations. gap = idle clocks after the start clock, 16 gives a start in the done clock.
class dv_demo_seq extends uvm_sequence #(dv_tlm);

  `uvm_object_utils(dv_demo_seq)

  int unsigned num_rand = 150;

  function new(string name = "dv_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit st, bit [15:0] a, bit [15:0] b);
    dv_tlm t = dv_tlm::type_id::create("t");
    start_item(t);
    t.reset = 0; t.start = st; t.a = a; t.b = b;
    finish_item(t);
  endtask

  task do_rst();
    dv_tlm t = dv_tlm::type_id::create("t");
    start_item(t);
    t.reset = 1;
    finish_item(t);
  endtask

  // idle clocks with random operands, start = st
  task noise(int unsigned n, bit st);
    repeat (n) cyc(st, $urandom, $urandom);
  endtask

  task op(bit [15:0] a, bit [15:0] b, int unsigned gap);
    cyc(1, a, b);
    noise(gap, 0);
  endtask

  task body;
    bit [15:0] v[10] = '{16'd0, 16'd1, 16'd2, 16'd3, 16'd255, 16'd256, 16'd32767, 16'd32768, 16'd65534, 16'd65535};

    noise(3, 0);
    // U1: simple divisions, each one waits for done and one idle clock
    op(100, 7, 17); op(0, 5, 17); op(7, 7, 17); op(1000, 10, 17); op(6, 3, 17); op(12, 4, 17);
    // U2: operand pairs from the edge values, back to back
    foreach (v[i]) foreach (v[j]) op(v[i], v[j], 16);
    noise(20, 0);
    // U3: division by zero, then a normal division (div0 must clear)
    op(123, 0, 3); op(100, 3, 17); op(0, 0, 2); op(65535, 0, 2); op(50, 7, 17);
    // U4: start while busy is ignored, operands change while busy
    cyc(1, 16'd1000, 16'd7); noise(6, 1); noise(10, 0);
    cyc(1, 16'd65535, 16'd2); noise(16, 1);
    noise(3, 0);
    // U5: reset in the middle of a division
    cyc(1, 16'd500, 16'd9); noise(6, 0); do_rst(); noise(20, 0);
    op(500, 9, 17);
    cyc(1, 16'd9, 16'd0); do_rst(); noise(3, 0);
    // U6: random operations
    repeat (num_rand) begin
      bit [15:0] a, b;
      int unsigned r = $urandom_range(99), gap;
      a = ($urandom_range(99) < 10) ? 16'h0000 : ($urandom_range(99) < 10) ? 16'hFFFF : 16'($urandom);
      b = (r < 10) ? 16'h0000 : (r < 20) ? 16'h0001 : (r < 30) ? 16'hFFFF : (r < 40) ? a : (r < 60) ? 16'($urandom_range(15)) : 16'($urandom);
      r = $urandom_range(99);
      gap = (r < 40) ? 16 : (r < 70) ? 17 : (r < 85) ? $urandom_range(15) : $urandom_range(30);
      if ($urandom_range(99) < 3) do_rst();
      else                        op(a, b, gap);
    end
    noise(20, 0);
  endtask

endclass
