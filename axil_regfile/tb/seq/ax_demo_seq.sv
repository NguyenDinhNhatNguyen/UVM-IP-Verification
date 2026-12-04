// Directed AXI4-Lite tests (reset values, strobes, read only register, wrong addresses, channel order, back pressure,
// read in parallel with a write), then random operations.
class ax_demo_seq extends uvm_sequence #(ax_tlm);

  `uvm_object_utils(ax_demo_seq)

  int unsigned num_rand = 400;

  function new(string name = "ax_demo_seq");
    super.new(name);
  endfunction

  task op(ax_op_e o, bit [7:0] wa = 0, bit [31:0] wd = 0, bit [3:0] ws = 4'hF, int unsigned awd = 0, int unsigned wdl = 0, int unsigned bd = 0, bit be = 0,
          bit [7:0] ra = 0, int unsigned ard = 0, int unsigned rd = 0, bit re = 0, int unsigned n = 0);
    ax_tlm t = ax_tlm::type_id::create("t");
    start_item(t);
    t.op = o; t.waddr = wa; t.wdata = wd; t.wstrb = ws; t.aw_delay = awd; t.w_delay = wdl; t.b_delay = bd; t.b_early = be;
    t.raddr = ra; t.ar_delay = ard; t.r_delay = rd; t.r_early = re; t.idle_n = n;
    finish_item(t);
  endtask

  task wr(bit [7:0] a, bit [31:0] d, bit [3:0] s = 4'hF, int unsigned awd = 0, int unsigned wdl = 0, int unsigned bd = 0, bit be = 0);
    op(OP_WR, a, d, s, awd, wdl, bd, be);
  endtask

  task rd(bit [7:0] a, int unsigned ard = 0, int unsigned rdl = 0, bit re = 0);
    op(OP_RD, 0, 0, 4'hF, 0, 0, 0, 0, a, ard, rdl, re);
  endtask

  task both(bit [7:0] wa, bit [31:0] wd, bit [3:0] ws, bit [7:0] ra);
    op(OP_BOTH, wa, wd, ws, 0, 0, 0, 0, ra, 0, 0, 0);
  endtask

  task idle(int unsigned n);   op(OP_IDLE, .n(n));   endtask

  task body;
    idle(5);
    // A1: reset values, read only register
    for (int i = 0; i < 4; i++) rd(i * 4);
    // A2: write and read back every register, full strobes
    wr(8'h00, 32'hDEADBEEF); wr(8'h04, 32'h01234567); wr(8'h08, 32'hFFFFFFFF);
    for (int i = 0; i < 3; i++) rd(i * 4);
    // A3: byte strobes: each lane alone, pairs, none
    wr(8'h00, 32'h0, 4'hF);
    for (int l = 0; l < 4; l++) begin wr(8'h00, 32'hAABBCCDD, 4'h1 << l); rd(8'h00); end
    wr(8'h04, 32'h0, 4'hF);
    wr(8'h04, 32'h11223344, 4'h3); rd(8'h04); wr(8'h04, 32'h55667788, 4'hC); rd(8'h04); wr(8'h04, 32'hCAFEF00D, 4'h5); rd(8'h04);
    wr(8'h08, 32'h99999999, 4'h0); rd(8'h08);
    wr(8'h08, 32'hA5A5A5A5, 4'hA); rd(8'h08);
    // every address class with every strobe class
    begin
      bit [7:0]  ad[5] = '{8'h00, 8'h04, 8'h08, 8'h0C, 8'h10};
      bit [3:0]  sc[4] = '{4'h0, 4'hF, 4'h2, 4'h5};
      foreach (ad[i]) foreach (sc[j]) begin wr(ad[i], 32'hC0DE0000 + i * 16 + j, sc[j]); rd(ad[i]); end
    end
    // A4: read only register and wrong addresses (error responses, no effect)
    wr(8'h0C, 32'h0BADF00D); rd(8'h0C);
    wr(8'h10, 32'h12345678); rd(8'h10); wr(8'h80, 32'h1); rd(8'h80); wr(8'hFC, 32'h2); rd(8'hFC);
    for (int i = 0; i < 3; i++) rd(i * 4);
    // A5: address and data in either order, same clock, delayed
    wr(8'h00, 32'h10101010, 4'hF, 0, 0); rd(8'h00);
    wr(8'h04, 32'h20202020, 4'hF, 0, 3); rd(8'h04);
    wr(8'h08, 32'h30303030, 4'hF, 3, 0); rd(8'h08);
    wr(8'h00, 32'h40404040, 4'hF, 5, 1); rd(8'h00);
    wr(8'h04, 32'h50505050, 4'hF, 1, 6); rd(8'h04);
    // A6: back pressure: late bready and rready, early bready and rready
    wr(8'h00, 32'h60606060, 4'hF, 0, 0, 5, 0); rd(8'h00, 0, 4, 0);
    wr(8'h04, 32'h70707070, 4'hF, 0, 0, 0, 1); rd(8'h04, 0, 0, 1);
    wr(8'h08, 32'h80808080, 4'hF, 2, 2, 8, 0); rd(8'h08, 3, 9, 0);
    // A7: read in parallel with a write (different registers, also wrong addresses)
    both(8'h00, 32'h0A0A0A0A, 4'hF, 8'h04); both(8'h04, 32'h0B0B0B0B, 4'h6, 8'h08); both(8'h08, 32'h0C0C0C0C, 4'h9, 8'h00);
    both(8'h0C, 32'h1, 4'hF, 8'h00); both(8'h20, 32'h2, 4'hF, 8'h04); both(8'h00, 32'h3, 4'hF, 8'h30);
    for (int i = 0; i < 4; i++) rd(i * 4);
    idle(3);
    // A8: random operations
    repeat (num_rand) begin
      int unsigned r = $urandom_range(99);
      bit [7:0] wa, ra;
      bit [31:0] d = $urandom;
      bit [3:0]  s = (($urandom_range(99)) < 40) ? 4'hF : 4'($urandom);
      int unsigned awd = ($urandom_range(99) < 40) ? $urandom_range(0, 6) : 0;
      int unsigned wdl = ($urandom_range(99) < 40) ? $urandom_range(0, 6) : 0;
      int unsigned bd  = ($urandom_range(99) < 30) ? $urandom_range(1, 6) : 0;
      bit          be  = $urandom_range(1);
      wa = ($urandom_range(99) < 15) ? 8'($urandom) : 8'($urandom_range(3) * 4);
      ra = ($urandom_range(99) < 15) ? 8'($urandom) : 8'($urandom_range(3) * 4);
      if (r < 40)      wr(wa, d, s, awd, wdl, bd, be);
      else if (r < 75) rd(ra, awd, bd, be);
      else if (r < 95) begin
        // parallel: the read must not use the register of the write
        if (wa[7:4] == 0 && ra[7:4] == 0 && wa[3:2] == ra[3:2]) ra[3:2] = ra[3:2] + 1;
        else if (wa[7:4] != 0 && ra[7:4] != 0) ra[7:4] = 0;
        if (wa[7:4] == 0 && ra[7:4] == 0 && wa[3:2] == ra[3:2]) ra[3:2] = ra[3:2] + 1;
        both(wa, d, s, ra);
      end
      else             idle($urandom_range(1, 5));
    end
    idle(10);
  endtask

endclass
