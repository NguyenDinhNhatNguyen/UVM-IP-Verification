// Directed: the standard vector "123456789", corner bytes, start alone, gaps inside a message.
// Then random messages of 1 to 16 bytes with random gaps.
class cr_demo_seq extends uvm_sequence #(cr_tlm);

  `uvm_object_utils(cr_demo_seq)

  int unsigned num_rand = 60;

  function new(string name = "cr_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit s, bit v, bit [7:0] d);
    cr_tlm t = cr_tlm::type_id::create("t");
    start_item(t);
    t.start = s; t.valid = v; t.data = d;
    finish_item(t);
  endtask

  task idle(int unsigned n);
    repeat (n) cyc(0, 0, $urandom);          // idle clocks carry a garbage byte
  endtask

  // one message: start together with the first byte, gap clocks between bytes (gap < 0: random 0 to 3)
  task msg(bit [7:0] b[], int gap);
    foreach (b[i]) begin
      cyc(i == 0, 1, b[i]);
      idle((gap >= 0) ? gap : $urandom_range(3));
    end
  endtask

  task body;
    bit [7:0] std[9]    = '{8'h31, 8'h32, 8'h33, 8'h34, 8'h35, 8'h36, 8'h37, 8'h38, 8'h39};
    bit [7:0] corner[6] = '{8'h00, 8'hFF, 8'h55, 8'hAA, 8'h01, 8'h80};
    bit [7:0] m[];

    idle(4);
    // K2: the standard vector, back to back, and again with gaps
    m = std;  msg(m, 0);  idle(3);
    m = std;  msg(m, 2);  idle(3);
    // K4: corner bytes
    m = corner;  msg(m, 0);  idle(3);
    // K6: start alone clears the CRC, K5: start together with the first byte restarts it
    cyc(0, 1, 8'hAB); cyc(0, 1, 8'hCD); idle(2);          // continue after a message with no start
    cyc(1, 0, $urandom); idle(2);                          // start alone
    cyc(0, 1, 8'h12); idle(2);                             // first byte after a start alone
    cyc(1, 1, 8'h34); cyc(0, 1, 8'h56); idle(2);           // start with a byte
    // message lengths 1, 3 and 16
    m = new[1];  m[0] = 8'hFF;  msg(m, 0);  idle(2);
    m = new[3];  foreach (m[i]) m[i] = $urandom;  msg(m, 0);  idle(2);
    m = new[16]; foreach (m[i]) m[i] = $urandom;  msg(m, 0);  idle(2);
    // K9: gaps of 0 to 4 clocks
    for (int g = 0; g <= 4; g++) begin
      m = new[5];
      foreach (m[i]) m[i] = $urandom;
      msg(m, g);
      idle(2);
    end
    // K3: random messages
    repeat (num_rand) begin
      m = new[$urandom_range(1, 16)];
      foreach (m[i]) m[i] = $urandom;
      if ($urandom_range(1)) begin cyc(1, 0, $urandom); idle($urandom_range(2)); end   // start alone before some messages
      msg(m, -1);
      idle($urandom_range(4));
    end
    idle(6);
  endtask

endclass
