//***************************************************************************************************************
// Interface of the divider with assertions for rules D1 to D5 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface dv_if (input logic clk, input logic rst);

  // driven by the testbench
  logic        start;
  logic [15:0] dividend, divisor;
  // driven by the DUT
  wire         busy, done, div0;
  wire  [15:0] quotient, remainder;

  initial begin
    start    = 0;
    dividend = 0;
    divisor  = 0;
  end

  // the DUT registers are unknown until the first reset
  // (one extra clock: rst is set at the same time as an edge of clk, the DUT may see it one edge later)
  bit seen_rst0, seen_rst;
  always @(posedge clk) begin
    if (rst === 1'b1) seen_rst0 <= 1'b1;
    if (seen_rst0)    seen_rst  <= 1'b1;
  end

  A_KNOWN: assert property (@(posedge clk) disable iff (!seen_rst)
    !$isunknown({busy, done}))
    else $error("A_KNOWN: busy or done is X or Z after the first reset");

  // D5: busy and done are never 1 together, done lasts one clock (a division by zero started in a done clock gives a second done)
  A_NOT_BOTH: assert property (@(posedge clk) disable iff (!seen_rst)
    !(busy && done))
    else $error("A_NOT_BOTH: busy and done are both 1");

  A_DONE_ONE: assert property (@(posedge clk) disable iff (!seen_rst)
    (done && !(start && divisor == 16'h0000)) |=> !done)
    else $error("A_DONE_ONE: done is 1 for more than one clock");

  // D2: 16 busy samples, then done
  A_LATENCY: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (start && !busy && !$past(rst) && divisor != 16'h0000) |=> busy [*16] ##1 (done && !busy))
    else $error("A_LATENCY: a division did not take 16 busy clocks and then done");

  // D3: division by zero answers in the next clock
  A_DIV0: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (start && !busy && !$past(rst) && divisor == 16'h0000) |=> (done && !busy && div0 && quotient == 16'hFFFF))
    else $error("A_DIV0: division by zero did not give done, div0 and quotient 0xFFFF in the next clock");

  C_START_BUSY: cover property (@(posedge clk) start && busy);
  C_START_DONE: cover property (@(posedge clk) start && done);

endinterface
