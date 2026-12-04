//***************************************************************************************************************
// Interface of the clock divider with assertions for rule C1 (reset) of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface cd_if (input logic clk, input logic rst);

  // driven by the testbench
  logic       cfg_we;
  logic [7:0] cfg_div;
  // driven by the DUT
  wire        clk_out;

  initial begin
    cfg_we  = 0;
    cfg_div = 0;
  end

  // the DUT registers are unknown until the first reset
  // (one extra clock: rst is set at the same time as an edge of clk, the DUT may see it one edge later)
  bit seen_rst0, seen_rst;
  always @(posedge clk) begin
    if (rst === 1'b1) seen_rst0 <= 1'b1;
    if (seen_rst0)    seen_rst  <= 1'b1;
  end

  A_KNOWN: assert property (@(posedge clk) disable iff (!seen_rst)
    !$isunknown(clk_out))
    else $error("A_KNOWN: clk_out is X or Z after the first reset");

  C_WRITE: cover property (@(posedge clk) cfg_we && !rst);
  C_OUT_RISE: cover property (@(posedge clk) $rose(clk_out));

endinterface
