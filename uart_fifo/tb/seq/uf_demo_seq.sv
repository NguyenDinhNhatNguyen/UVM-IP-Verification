// Directed tests (transmit, receive, FIFO full, overflow flags, clear, framing error, pop of an empty FIFO), then random clocks.
class uf_demo_seq extends uvm_sequence #(uf_tlm);

  `uvm_object_utils(uf_demo_seq)

  localparam int unsigned DIV = 8;
  int unsigned num_rand = 3000;

  function new(string name = "uf_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit push = 0, bit [7:0] din = 0, bit pop = 0, bit clr = 0, bit rxf = 0, bit [7:0] rb = 0, bit rbad = 0, int unsigned rgap = 0);
    uf_tlm t = uf_tlm::type_id::create("t");
    start_item(t);
    t.reset = 0; t.push = push; t.din = din; t.pop = pop; t.clr = clr; t.rxf = rxf; t.rbyte = rb; t.rbad = rbad; t.rgap = rgap;
    finish_item(t);
  endtask

  task do_rst();
    uf_tlm t = uf_tlm::type_id::create("t");
    start_item(t);
    t.reset = 1;
    finish_item(t);
  endtask

  task idle(int unsigned n);   repeat (n) cyc();   endtask
  task push(bit [7:0] d);      cyc(1, d);          endtask
  task pop();                  cyc(0, 0, 1);       endtask
  task clr();                  cyc(0, 0, 0, 1);    endtask
  task rxf(bit [7:0] b, bit bad = 0, int unsigned gap = 0);   cyc(0, 0, 0, 0, 1, b, bad, gap);   endtask

  task body;
    idle(5);
    // U1: reset state, pop of an empty FIFO
    pop(); pop(); idle(2);
    // U2: transmit one byte, then several (0x00, 0xFF, other), wait until the line is idle
    push(8'hA5); idle(12 * DIV);
    push(8'h00); push(8'hFF); push(8'h3C); push(8'h81); idle(50 * DIV);
    // U3: fill the transmit FIFO to the top (the first byte is taken by the transmitter at once): 17 and 18 pushes
    for (int i = 0; i < 18; i++) push(8'h10 + i);
    idle(2); clr(); idle(2);                         // tx_ovf was set by the 18th push, now cleared
    idle(200 * DIV);
    // U4: push while the FIFO is full, clear in the same clock as the overflow
    for (int i = 0; i < 17; i++) push(8'h40 + i);
    cyc(1, 8'hEE, 0, 1);                             // push into a full FIFO and clr in the same clock: the flag stays set
    idle(3); clr(); idle(200 * DIV);
    // U5: receive: single bytes, back to back, with gaps
    rxf(8'h55); idle(14 * DIV); pop(); idle(2);
    rxf(8'h00); rxf(8'hFF); rxf(8'h81, 0, 2); rxf(8'hC3, 0, 1); idle(60 * DIV);
    for (int i = 0; i < 4; i++) pop();
    idle(5);
    // U6: fill the receive FIFO with 16 bytes, read nothing, 17th byte is dropped, flag set, clear
    for (int i = 0; i < 17; i++) rxf(8'h60 + i);
    idle(200 * DIV);
    pop(); idle(2); clr(); idle(3);
    for (int i = 0; i < 16; i++) pop();
    idle(5);
    // U7: simultaneous pop and push on the receive side, pop while a byte arrives
    for (int i = 0; i < 16; i++) rxf(8'h90 + i);
    idle(160 * DIV);
    rxf(8'hAB); idle(8 * DIV);
    for (int i = 0; i < 40; i++) begin pop(); idle(DIV); end
    idle(100);
    // U8: framing error (stop bit low), then good frames
    rxf(8'h77, 1); rxf(8'h12); idle(30 * DIV); clr(); idle(2);
    rxf(8'h34, 1, 2); idle(25 * DIV); pop(); pop(); idle(2); clr(); idle(3);
    // U9: reset in the middle of work (after the serial lines are idle)
    for (int i = 0; i < 5; i++) push(8'hD0 + i);
    idle(5 * DIV);
    do_rst(); idle(5 * DIV);
    rxf(8'h5A); idle(15 * DIV); pop(); idle(3);
    // U10: random clocks
    repeat (num_rand) begin
      int unsigned r = $urandom_range(99);
      bit [7:0] d = $urandom;
      if      (r < 22) push(d);
      else if (r < 40) pop();
      else if (r < 42) clr();
      else if (r < 50) rxf(d, ($urandom_range(99) < 8), ($urandom_range(99) < 30) ? $urandom_range(1, 3) : 0);
      else if (r < 55) cyc(1, d, 1);
      else             idle($urandom_range(1, 12));
    end
    idle(300 * DIV);
  endtask

endclass
