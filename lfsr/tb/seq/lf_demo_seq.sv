// Directed tests for the rules of docs/spec.md (reset value, steps, hold, loads, priority, a full period, tap masks),
// then random clocks.
class lf_demo_seq extends uvm_sequence #(lf_tlm);

  `uvm_object_utils(lf_demo_seq)

  localparam bit [15:0] POLY = 16'hB400;

  int unsigned num_rand = 600;

  function new(string name = "lf_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit ld, bit [15:0] sd, bit e, bit [15:0] tp);
    lf_tlm t = lf_tlm::type_id::create("t");
    start_item(t);
    t.reset = 0; t.load = ld; t.seed = sd; t.en = e; t.taps = tp;
    finish_item(t);
  endtask

  task do_rst();
    lf_tlm t = lf_tlm::type_id::create("t");
    start_item(t);
    t.reset = 1;
    finish_item(t);
  endtask

  task steps(int unsigned n, bit [15:0] tp);
    repeat (n) cyc(0, $urandom, 1, tp);
  endtask

  task hold(int unsigned n, bit [15:0] tp);
    repeat (n) cyc(0, $urandom, 0, tp);
  endtask

  task body;
    bit [15:0] seeds[4] = '{16'hACE1, 16'hFFFF, 16'h0001, 16'h8000};
    bit [15:0] polys[3] = '{16'hD008, 16'h0001, 16'hFFFF};

    hold(3, POLY);
    // U1: reset value, then 20 steps
    steps(20, POLY);
    // U2: hold
    hold(5, POLY);
    // U3: loads
    foreach (seeds[i]) begin cyc(1, seeds[i], 0, POLY); steps(8, POLY); hold(2, POLY); end
    // U4: seed 0
    cyc(1, 16'h0000, 0, POLY); steps(4, POLY);
    // U5: load and en in the same clock
    cyc(1, 16'h1234, 1, POLY); steps(4, POLY);
    cyc(1, 16'h0000, 1, POLY); steps(2, POLY);
    // U6: reset in the middle of a run, with load and en set
    steps(5, POLY);
    cyc(1, 16'h4321, 1, POLY);
    do_rst();
    steps(4, POLY);
    cyc(0, 16'h0000, 1, POLY);
    do_rst();
    hold(2, POLY);
    // U7: a full period
    cyc(1, 16'h0001, 0, POLY);
    steps(65540, POLY);
    // U8: zero taps, the register drains to 0
    cyc(1, 16'h8001, 0, 16'h0000);
    steps(20, 16'h0000);
    hold(3, 16'h0000);
    // U9: other tap masks
    foreach (polys[i]) begin cyc(1, 16'hACE1, 0, polys[i]); steps(40, polys[i]); end
    // U10: random clocks
    begin
      bit [15:0] tp = POLY;
      repeat (num_rand) begin
        bit [15:0] sd;
        int unsigned r = $urandom_range(99);
        if ($urandom_range(99) < 8) begin
          tp = ($urandom_range(99) < 60) ? POLY : ($urandom_range(99) < 20) ? 16'h0000 : 16'($urandom);
        end
        sd = ($urandom_range(99) < 10) ? 16'h0000 : ($urandom_range(99) < 10) ? 16'hFFFF : 16'($urandom);
        if ($urandom_range(99) < 2) do_rst();
        else                        cyc(r < 15, sd, ($urandom_range(99) < 70), tp);
      end
    end
    hold(6, POLY);
  endtask

endclass
