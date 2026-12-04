//***************************************************************************************************************
// Interface of cdc_handshake. It generates the two clocks and the two resets. The periods (ns) can be changed
// during the run with set_clk. The destination clock starts 0.37 ns late, and all periods are multiples of 1 ns,
// so an edge of the source clock never coincides with an edge of the destination clock.
//   Plusargs: +SRC_PERIOD=<f> (default 10)  +DST_PERIOD=<f> (default 10)
//***************************************************************************************************************
`timescale 1ns/1ps

interface ch_if;

  logic        src_clk = 1'b0, dst_clk = 1'b0;
  logic        src_rst_n = 1'b0, dst_rst_n = 1'b0;
  // source domain
  logic        src_valid = 1'b0;
  logic [31:0] src_data  = 32'h0;
  wire         src_ready;
  // destination domain
  wire         dst_valid;
  wire  [31:0] dst_data;

  real src_period = 10.0, dst_period = 10.0;
  bit  reset_done = 0;

  initial begin
    void'($value$plusargs("SRC_PERIOD=%f", src_period));
    void'($value$plusargs("DST_PERIOD=%f", dst_period));
    fork
      forever #(src_period / 2.0) src_clk = ~src_clk;
      begin
        #0.37;
        forever #(dst_period / 2.0) dst_clk = ~dst_clk;
      end
    join_none
  end

  // simulation time in ns (this file has the time scale of the testbench)
  function real now_ns();
    return $realtime;
  endfunction

  task set_clk(real sp, real dp);
    src_period = sp;
    dst_period = dp;
  endtask

  // Both resets are low for 5 clocks of each domain and are released together, on a falling edge of each clock
  task do_reset();
    src_rst_n = 1'b0;
    dst_rst_n = 1'b0;
    repeat (5) @(posedge src_clk);
    repeat (5) @(posedge dst_clk);
    @(negedge src_clk); src_rst_n = 1'b1;
    @(negedge dst_clk); dst_rst_n = 1'b1;
    repeat (3) @(posedge src_clk);
    reset_done = 1;
  endtask

  // the DUT registers are unknown until the first reset
  bit seen_src, seen_dst;
  always @(posedge src_clk) if (src_rst_n === 1'b0) seen_src <= 1'b1;
  always @(posedge dst_clk) if (dst_rst_n === 1'b0) seen_dst <= 1'b1;

  // C2: src_ready is 0 in the clock after an accept
  A_READY_DROPS: assert property (@(posedge src_clk) disable iff (!src_rst_n || !seen_src || $isunknown(src_ready))
    (src_valid && src_ready) |=> !src_ready)
    else $error("A_READY_DROPS: src_ready stayed 1 after an accept");

  // stimulus rule: the source holds src_valid and src_data until accepted
  A_SRC_HOLD: assert property (@(posedge src_clk) disable iff (!src_rst_n || !seen_src || $isunknown(src_ready))
    (src_valid && !src_ready) |=> (src_valid && $stable(src_data)))
    else $error("A_SRC_HOLD: src_valid dropped or src_data changed before the accept");

  // C3: dst_valid lasts one destination clock
  A_DST_PULSE: assert property (@(posedge dst_clk) disable iff (!dst_rst_n || !seen_dst || $isunknown(dst_valid))
    dst_valid |=> !dst_valid)
    else $error("A_DST_PULSE: dst_valid lasted more than one destination clock");

  A_READY_KNOWN: assert property (@(posedge src_clk) disable iff (!src_rst_n || !seen_src)
    !$isunknown(src_ready))
    else $error("A_READY_KNOWN: src_ready is X or Z");

  A_VALID_KNOWN: assert property (@(posedge dst_clk) disable iff (!dst_rst_n || !seen_dst)
    !$isunknown(dst_valid))
    else $error("A_VALID_KNOWN: dst_valid is X or Z");

  C_DELIVER: cover property (@(posedge dst_clk) dst_valid);

endinterface
