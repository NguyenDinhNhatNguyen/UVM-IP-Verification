// Directed: corner data, five clock ratios with gaps of 0, 1, 5 and 80 source clocks, a word that waits for
// src_ready. Then random clock ratios, gaps and data.
class ch_demo_seq extends uvm_sequence #(ch_tlm);

  `uvm_object_utils(ch_demo_seq)

  int unsigned num_rand = 120;

  function new(string name = "ch_demo_seq");
    super.new(name);
  endfunction

  task clk(real sp, real dp);
    ch_tlm t = ch_tlm::type_id::create("t");
    start_item(t);
    t.op = OP_CLK; t.src_period = sp; t.dst_period = dp;
    finish_item(t);
  endtask

  task send(bit [31:0] d, int unsigned gap);
    ch_tlm t = ch_tlm::type_id::create("t");
    start_item(t);
    t.op = OP_SEND; t.data = d; t.gap = gap;
    finish_item(t);
  endtask

  task body;
    real dp[5]  = '{2.0, 4.0, 10.0, 20.0, 40.0};
    int unsigned gp[4] = '{0, 1, 5, 80};
    real sp[3]  = '{4.0, 10.0, 16.0};
    real dr[6]  = '{2.0, 6.0, 10.0, 14.0, 30.0, 60.0};

    // C1: corner data at the first ratio
    clk(10.0, 10.0);
    send(32'h0000_0000, 5); send(32'hFFFF_FFFF, 5); send(32'hA5A5_5A5A, 80); send(32'h0000_0001, 0); send(32'h8000_0000, 2);
    // C2: five ratios, four gaps, three words each (zero, ones, random)
    foreach (dp[r]) begin
      clk(10.0, dp[r]);
      foreach (gp[g]) begin
        send(32'h0000_0000, gp[g]); send(32'hFFFF_FFFF, gp[g]); send($urandom, gp[g]);
      end
    end
    // C3, C4: the word waits for src_ready (gap 0), garbage after every accept is done by the driver
    clk(10.0, 20.0);
    repeat (6) send($urandom, 0);
    // C5: random clock ratios, gaps and data
    repeat (num_rand) begin
      if ($urandom_range(5) == 0) clk(sp[$urandom_range(2)], dr[$urandom_range(5)]);
      send($urandom, ($urandom_range(3) == 0) ? $urandom_range(80) : $urandom_range(6));
    end
    send($urandom, 80);
  endtask

endclass
