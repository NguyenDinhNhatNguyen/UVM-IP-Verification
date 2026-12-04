//***************************************************************************************************************
// Interface of the LFSR with assertions for rules F1 and F4 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface lf_if (input logic clk, input logic rst);

  // driven by the testbench
  logic        load, en;
  logic [15:0] seed, taps;
  // driven by the DUT
  wire  [15:0] q;

  initial begin
    load = 0;
    en   = 0;
    seed = 0;
    taps = 16'hB400;
  end

  // the DUT register is unknown until the first reset
  // (one extra clock: rst is set at the same time as an edge of clk, the DUT may see it one edge later)
  bit seen_rst0, seen_rst;
  always @(posedge clk) begin
    if (rst === 1'b1) seen_rst0 <= 1'b1;
    if (seen_rst0)    seen_rst  <= 1'b1;
  end

  A_Q_KNOWN: assert property (@(posedge clk) disable iff (!seen_rst)
    !$isunknown(q))
    else $error("A_Q_KNOWN: q is X or Z after the first reset");

  // F1: the clock after a reset edge shows 0x0001
  A_RESET_VALUE: assert property (@(posedge clk) disable iff (!seen_rst)
    rst |=> (q == 16'h0001))
    else $error("A_RESET_VALUE: q is not 0x0001 after a clock with rst");

  // F4: no load, no step: q keeps its value
  A_HOLD: assert property (@(posedge clk) disable iff (!seen_rst || $isunknown(q))
    (!rst && !load && !en) |=> $stable(q))
    else $error("A_HOLD: q changed without load or en");

  C_STEP: cover property (@(posedge clk) !rst && !load && en);
  C_LOAD: cover property (@(posedge clk) !rst && load);

endinterface
