// Directed: write all addresses, read all back, read and write of the same address in the same clock, over-writes.
// Then random traffic (all addresses have been written by then).
class rm_demo_seq extends uvm_sequence #(rm_tlm);

  `uvm_object_utils(rm_demo_seq)

  int unsigned num_rand = 400;

  function new(string name = "rm_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit we, bit [4:0] wa, bit [7:0] wd, bit re, bit [4:0] ra);
    rm_tlm t = rm_tlm::type_id::create("t");
    start_item(t);
    t.wr_en = we; t.wr_addr = wa; t.wr_data = wd; t.rd_en = re; t.rd_addr = ra;
    finish_item(t);
  endtask

  task idle(int unsigned n);
    repeat (n) cyc(0, $urandom, $urandom, 0, $urandom);
  endtask

  task body;
    idle(4);
    // M1, M4, M5: write all addresses with data that depends on the address, corners at the ends
    for (int a = 0; a < 32; a++)
      cyc(1, a, (a == 0) ? 8'h00 : (a == 31) ? 8'hFF : (8'(a) * 8'd7 + 8'd3), 0, 0);
    idle(2);
    // read all back, back to back
    for (int a = 0; a < 32; a++) cyc(0, 0, 0, 1, a);
    idle(3);
    // M3: write new data and read the same address in the same clock (old data), then read again (new data)
    for (int a = 0; a < 32; a++) begin
      cyc(1, a, 8'(~a) ^ 8'h5A, 1, a);
      cyc(0, 0, 0, 1, a);
    end
    idle(3);
    // M4: over-write single addresses and read the neighbours
    for (int a = 0; a < 32; a += 5) begin
      cyc(1, a, 8'hC3, 0, 0);
      cyc(0, 0, 0, 1, (a + 31) % 32);
      cyc(0, 0, 0, 1, a);
      cyc(0, 0, 0, 1, (a + 1) % 32);
    end
    idle(3);
    // M2: single reads with gaps
    for (int a = 0; a < 8; a++) begin cyc(0, 0, 0, 1, 4 * a); idle(a % 3); end
    // M6: random traffic
    repeat (num_rand) begin
      bit we = ($urandom_range(99) < 50);
      bit re = ($urandom_range(99) < 50);
      // half of the random clocks use the same address for both ports
      bit [4:0] wa = $urandom;
      bit [4:0] ra = ($urandom_range(1)) ? wa : 5'($urandom);
      cyc(we, wa, $urandom, re, ra);
    end
    idle(6);
  endtask

endclass
