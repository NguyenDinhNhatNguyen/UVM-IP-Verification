// Directed tests for the rules of docs/spec.md (every delay, timeouts, errors, strobes, unmapped addresses, recovery
// after a timeout), then random accesses.
class br_demo_seq extends uvm_sequence #(br_tlm);

  `uvm_object_utils(br_demo_seq)

  int unsigned num_rand = 400;

  function new(string name = "br_demo_seq");
    super.new(name);
  endfunction

  task op(br_op_e o, bit [7:0] a = 0, bit [31:0] d = 0, bit [3:0] s = 4'hF, int unsigned dly = 1, bit se = 0, int unsigned n = 0);
    br_tlm t = br_tlm::type_id::create("t");
    start_item(t);
    t.op = o; t.addr = a; t.data = d; t.strb = s; t.delay = dly; t.serr = se; t.wait_n = n;
    finish_item(t);
  endtask

  task wr(bit [7:0] a, bit [31:0] d, bit [3:0] s = 4'hF, int unsigned dly = 1, bit se = 0);   op(OP_WR, a, d, s, dly, se);   endtask
  task rd(bit [7:0] a, int unsigned dly = 1, bit se = 0);                                      op(OP_RD, a, 0, 4'hF, dly, se); endtask
  task idle(int unsigned n);                                                                   op(OP_WAIT, .n(n));            endtask

  task body;
    idle(5);
    // W1: every word, write and read back
    for (int i = 0; i < 16; i++) wr(i * 4, 32'h1000_0000 + i * 32'h0101_0101);
    for (int i = 0; i < 16; i++) rd(i * 4);
    // W2: every delay from 1 to 15, read and write
    for (int dly = 1; dly <= 15; dly++) begin wr(8'h08, 32'hA000_0000 + dly, 4'hF, dly); rd(8'h08, dly); end
    // W3: timeouts: the write must not change the memory
    wr(8'h10, 32'h1111_1111); wr(8'h10, 32'hDEAD_BEEF, 4'hF, 16); rd(8'h10);
    for (int dly = 17; dly <= 22; dly += 5) begin wr(8'h14, 32'hBAD0_0000 + dly, 4'hF, dly); rd(8'h14, dly); end
    rd(8'h10, 16); rd(8'h10);
    // W4: slave errors and unmapped addresses
    wr(8'h18, 32'h2222_2222); wr(8'h18, 32'h3333_3333, 4'hF, 3, 1); rd(8'h18); rd(8'h18, 2, 1);
    wr(8'h40, 32'h1); rd(8'h40); wr(8'h80, 32'h2, 4'hF, 5); rd(8'h80, 7); wr(8'hFC, 32'h3); rd(8'hFC);
    for (int i = 0; i < 4; i++) rd(i * 4 + 8'h18);
    // W5: strobes
    wr(8'h20, 32'h0, 4'hF);
    for (int l = 0; l < 4; l++) begin wr(8'h20, 32'hAABBCCDD, 4'h1 << l, 2); rd(8'h20); end
    wr(8'h24, 32'h0, 4'hF); wr(8'h24, 32'h55667788, 4'h0); rd(8'h24); wr(8'h24, 32'h12345678, 4'h6); rd(8'h24); wr(8'h24, 32'h9ABCDEF0, 4'hD, 4); rd(8'h24, 4);
    // W6: a timeout followed at once by normal accesses
    wr(8'h28, 32'h77777777, 4'hF, 16); wr(8'h28, 32'h88888888); rd(8'h28); rd(8'h28, 16); rd(8'h28);
    // W7: random accesses
    repeat (num_rand) begin
      int unsigned r = $urandom_range(99), dly;
      bit [7:0] a;
      bit [31:0] d = $urandom;
      bit [3:0]  s = ($urandom_range(99) < 40) ? 4'hF : 4'($urandom);
      bit se = ($urandom_range(99) < 6);
      dly = ($urandom_range(99) < 40) ? 1 : ($urandom_range(99) < 80) ? $urandom_range(2, 8) : ($urandom_range(99) < 75) ? $urandom_range(9, 15) : $urandom_range(16, 20);
      a = ($urandom_range(99) < 10) ? 8'($urandom) : 8'($urandom_range(15) * 4);
      if (r < 45)      wr(a, d, s, dly, se);
      else if (r < 90) rd(a, dly, se);
      else             idle($urandom_range(1, 4));
    end
    idle(10);
  endtask

endclass
