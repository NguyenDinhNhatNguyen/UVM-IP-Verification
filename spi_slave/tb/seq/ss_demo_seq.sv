// Directed frames in the four SPI modes (several half periods, multi byte frames, edge byte values), aborted frames,
// then random frames.
class ss_demo_seq extends uvm_sequence #(ss_tlm);

  `uvm_object_utils(ss_demo_seq)

  int unsigned num_rand = 60;

  function new(string name = "ss_demo_seq");
    super.new(name);
  endfunction

  task idle(int unsigned n);
    ss_tlm t = ss_tlm::type_id::create("t");
    start_item(t);
    t.op = OP_IDLE; t.idle_n = n;
    finish_item(t);
  endtask

  // frame of nbits bits, the mosi bytes are taken from m (padded with random bytes)
  task frame(bit [1:0] mode, int unsigned h, bit [7:0] tx, int unsigned nbits, bit [7:0] m[$]);
    ss_tlm t = ss_tlm::type_id::create("t");
    int unsigned nb = (nbits + 7) / 8;
    start_item(t);
    t.op = OP_FRAME; t.cpol = mode[1]; t.cpha = mode[0]; t.h = h; t.tx = tx; t.nbits = nbits;
    t.mosi = new[(nb == 0) ? 1 : nb];
    foreach (t.mosi[i]) t.mosi[i] = (i < m.size()) ? m[i] : $urandom;
    finish_item(t);
  endtask

  task byte1(bit [1:0] mode, int unsigned h, bit [7:0] tx, bit [7:0] m);
    bit [7:0] q[$];
    q.push_back(m);
    frame(mode, h, tx, 8, q);
  endtask

  task body;
    bit [7:0] q[$];
    bit [7:0] vals[5] = '{8'h00, 8'hFF, 8'hA5, 8'h5A, 8'h81};
    int unsigned hs[4] = '{8, 9, 12, 16};
    bit [7:0] cl[3] = '{8'h00, 8'hFF, 8'h3C};

    idle(10);
    // S1: every mode, every half period, a byte in each direction
    for (int m = 0; m < 4; m++)
      foreach (hs[k]) byte1(m, hs[k], 8'hA5 ^ k, 8'h3C + k);
    // S2: edge values on both lines, every mode
    for (int m = 0; m < 4; m++)
      foreach (vals[i]) begin byte1(m, 8, vals[i], vals[(i + 2) % 5]); end
    // all combinations of the byte classes (0x00, 0xFF, other) on the two lines
    foreach (cl[i]) foreach (cl[j]) byte1((i + j) % 4, 8, cl[i], cl[j]);
    // S3: multi byte frames
    for (int m = 0; m < 4; m++) begin
      q = '{8'h12, 8'h34, 8'h56, 8'h78};
      frame(m, 8, 8'hC3, 32, q);
      q = '{8'hFF, 8'h00};
      frame(m, 10, 8'h96, 16, q);
    end
    // S4: aborted frames: cs_n goes high after 1, 3, 7 bits, and after 8 + 3 bits, then a good frame
    for (int m = 0; m < 4; m++) begin
      q = '{8'hFF};  frame(m, 8, 8'h55, 1, q);   byte1(m, 8, 8'hAA, 8'h0F);
      q = '{8'hA7};  frame(m, 8, 8'h55, 3, q);   byte1(m, 8, 8'h66, 8'hF0);
      q = '{8'h7E};  frame(m, 9, 8'hF1, 7, q);   byte1(m, 8, 8'h1E, 8'hE1);
      q = '{8'h12, 8'hE0}; frame(m, 8, 8'h77, 11, q); byte1(m, 8, 8'h88, 8'h99);
    end
    // S5: a frame with cs_n idle in between, clean restart
    idle(40);
    // S6: random frames
    repeat (num_rand) begin
      bit [1:0] m = $urandom_range(3);
      int unsigned h = $urandom_range(8, 16);
      int unsigned nb = $urandom_range(1, 3);
      int unsigned nbits = nb * 8;
      bit [7:0] tx = $urandom;
      int unsigned r = $urandom_range(99);
      if (r < 10) tx = 8'h00; else if (r < 20) tx = 8'hFF;
      if (r > 85) nbits = $urandom_range(1, 8 * nb - 1);
      q.delete();
      for (int i = 0; i < nb; i++) q.push_back(($urandom_range(99) < 10) ? 8'h00 : ($urandom_range(99) < 10) ? 8'hFF : $urandom);
      frame(m, h, tx, nbits, q);
      if ($urandom_range(99) < 30) idle($urandom_range(1, 30));
    end
    idle(30);
  endtask

endclass
