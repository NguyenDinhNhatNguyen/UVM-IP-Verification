//***************************************************************************************************************
// Interface of the debouncer with assertions for rules B1 and B4 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface db_if (input logic clk, input logic rst);

  // driven by the testbench
  logic din;
  // driven by the DUT
  wire  dout, rise, fall;

  initial din = 0;

  // the DUT registers are unknown until the first reset
  // (one extra clock: rst is set at the same time as an edge of clk, the DUT may see it one edge later)
  bit seen_rst0, seen_rst;
  always @(posedge clk) begin
    if (rst === 1'b1) seen_rst0 <= 1'b1;
    if (seen_rst0)    seen_rst  <= 1'b1;
  end

  A_KNOWN: assert property (@(posedge clk) disable iff (!seen_rst)
    !$isunknown({dout, rise, fall}))
    else $error("A_KNOWN: dout, rise or fall is X or Z after the first reset");

  // B4: rise and fall are one clock pulses that come with the change of dout
  A_RISE: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (!$isunknown($past(dout)) && !$past(rst) && !$past(rst, 2)) |-> rise == (dout && !$past(dout)))
    else $error("A_RISE: rise is not exactly the clock where dout goes 0 to 1");

  A_FALL: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (!$isunknown($past(dout)) && !$past(rst) && !$past(rst, 2)) |-> fall == (!dout && $past(dout)))
    else $error("A_FALL: fall is not exactly the clock where dout goes 1 to 0");

  C_RISE: cover property (@(posedge clk) rise);
  C_FALL: cover property (@(posedge clk) fall);

endinterface
