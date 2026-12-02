// Directed: corner data on every channel with long gaps, then a burst of back-to-back requests until the queue is
// full. Then random requests with random gaps.
class mx_demo_seq extends uvm_sequence #(mx_tlm);

  `uvm_object_utils(mx_demo_seq)

  int unsigned num_rand = 60;

  function new(string name = "mx_demo_seq");
    super.new(name);
  endfunction

  // idle < 0 keeps the random gap
  task req(bit [1:0] ch, bit [31:0] d, int idle = -1);
    mx_tlm r = mx_tlm::type_id::create("r");
    start_item(r);
    assert(r.randomize());
    r.chan = ch;
    r.data = d;
    if (idle >= 0) r.idle_clks = idle;
    finish_item(r);
  endtask

  task body;
    bit [31:0] corner[7] = '{32'h00000000, 32'hFFFFFFFF, 32'h12345678, 32'h80000001,
                             32'hFF000000, 32'h00FF0000, 32'h0000FF00};
    // X2, X3: every corner word on every channel, one at a time
    foreach (corner[i])
      for (int ch = 0; ch < 4; ch++) req(ch, corner[i], 30);
    // every channel accepted at a low and at a mid queue level (the first word is still being sent)
    for (int ch = 0; ch < 4; ch++) begin
      req(0,  $urandom, 40);   // queue empty
      req(ch, $urandom, 0);    // 1 word outstanding: low
      req(0,  $urandom, 0);    // 2 outstanding
      req(0,  $urandom, 0);    // 3 outstanding
      req(ch, $urandom, 0);    // 4 outstanding: mid
    end
    // X5, X8: burst of back-to-back requests, the driver waits when q_full is high
    for (int i = 0; i < 16; i++) req(i % 4, $urandom, 0);
    req(0, 32'h0, 40);
    // X9: random requests
    repeat (num_rand) begin
      mx_tlm r = mx_tlm::type_id::create("r");
      start_item(r);
      assert(r.randomize());
      finish_item(r);
    end
  endtask

endclass
