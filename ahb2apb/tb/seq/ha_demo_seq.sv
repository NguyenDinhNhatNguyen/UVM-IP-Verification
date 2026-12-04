// Directed tests for the rules of docs/spec.md (single transfers, every APB wait state, back to back transfers,
// IDLE, BUSY and not selected address phases, ERROR responses), then random transfers.
class ha_demo_seq extends uvm_sequence #(ha_tlm);

  `uvm_object_utils(ha_demo_seq)

  int unsigned num_rand = 300;

  function new(string name = "ha_demo_seq");
    super.new(name);
  endfunction

  task item(ha_kind_e k, bit [7:0] a = 0, bit [31:0] d = 0, int unsigned dly = 0, bit er = 0, bit sq = 0, int unsigned n = 0);
    ha_tlm t = ha_tlm::type_id::create("t");
    start_item(t);
    t.kind = k; t.addr = a; t.data = d; t.dly = dly; t.err = er; t.seq = sq; t.n = n;
    finish_item(t);
  endtask

  task wr(bit [7:0] a, bit [31:0] d, int unsigned dly = 0, bit er = 0, bit sq = 0);  item(K_WR, a, d, dly, er, sq);  endtask
  task rd(bit [7:0] a, int unsigned dly = 0, bit er = 0, bit sq = 0);               item(K_RD, a, 0, dly, er, sq);  endtask
  task idle(int unsigned n);                                                        item(K_IDLE, .n(n));            endtask
  task busy();                                                                      item(K_BUSY, $urandom);         endtask
  task nosel(bit [7:0] a);                                                          item(K_NOSEL, a, $urandom);     endtask

  task body;
    idle(4);
    // H2: every word, write then read, with an idle clock in between
    for (int i = 0; i < 16; i++) begin wr(i * 4, 32'h1000_0000 + i * 32'h0101_0101); idle(1); end
    for (int i = 0; i < 16; i++) begin rd(i * 4); idle(1); end
    // H3: every APB wait state count from 0 to 7, write then read
    for (int d = 0; d <= 7; d++) begin wr(8'h08, 32'hA000_0000 + d, d); idle(1); rd(8'h08, d); idle(1); end
    for (int d = 8; d <= 10; d++) begin wr(8'h0C, 32'hB000_0000 + d, d); rd(8'h0C, d); end
    // H4: back to back transfers (NONSEQ then SEQ), read after write, write after read
    wr(8'h10, 32'h1111_1111); rd(8'h10, 0, 0, 1); rd(8'h10, 0, 0, 1); wr(8'h14, 32'h2222_2222, 0, 0, 1); rd(8'h14, 0, 0, 1);
    wr(8'h18, 32'h3333_3333, 2); wr(8'h1C, 32'h4444_4444, 0, 0, 1); rd(8'h18, 1, 0, 1); rd(8'h1C, 3, 0, 1);
    for (int i = 0; i < 8; i++) wr(8'h20 + i * 4, 32'hC0DE_0000 + i, i % 3, 0, i != 0);
    for (int i = 0; i < 8; i++) rd(8'h20 + i * 4, (i + 1) % 3, 0, i != 0);
    // H5: IDLE, BUSY and not selected address phases between transfers
    wr(8'h04, 32'h5555_5555); busy(); rd(8'h04); nosel(8'h08); wr(8'h08, 32'h6666_6666); nosel(8'h04); rd(8'h08);
    busy(); busy(); wr(8'h0C, 32'h7777_7777, 1); idle(3); rd(8'h0C); nosel(8'h0C); nosel(8'h0C); idle(2);
    // H6: ERROR responses, the next transfer is cancelled after the first ERROR clock
    wr(8'h30, 32'h8888_8888); wr(8'h30, 32'hDEAD_BEEF, 0, 1); rd(8'h30); rd(8'h30, 0, 1); rd(8'h30);
    wr(8'h34, 32'h9999_9999, 2, 1); rd(8'h34, 3, 1); rd(8'h34); wr(8'h34, 32'h1234_5678, 4); rd(8'h34, 0, 1, 1); rd(8'h34);
    wr(8'h40, 32'h1); rd(8'h40); wr(8'h80, 32'h2, 2); rd(8'h80, 5); wr(8'hFC, 32'h3); rd(8'hFC); idle(2);
    wr(8'h38, 32'hAAAA_0001, 0, 1); wr(8'h38, 32'hAAAA_0002); rd(8'h38); idle(1); rd(8'h40); wr(8'h38, 32'hAAAA_0003); rd(8'h38);
    // H7: random transfers
    repeat (num_rand) begin
      int unsigned r = $urandom_range(99);
      bit [7:0] a = ($urandom_range(9) == 0) ? $urandom : ($urandom_range(15) * 4);
      bit       sq = $urandom_range(1);
      int unsigned dly = ($urandom_range(3) == 0) ? $urandom_range(9) : $urandom_range(2);
      bit       er = ($urandom_range(11) == 0);
      if (r < 35)      wr(a, $urandom, dly, er, sq);
      else if (r < 70) rd(a, dly, er, sq);
      else if (r < 78) idle($urandom_range(1, 3));
      else if (r < 84) busy();
      else if (r < 90) nosel(a);
      else             rd(a, dly, 0, sq);
    end
    idle(8);
  endtask

endclass
