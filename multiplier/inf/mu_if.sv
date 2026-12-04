//***************************************************************************************************************
// Interface of the multiplier with assertions for rules M1 and M2 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface mu_if (input logic clk, input logic rst);

  // driven by the testbench
  logic               in_valid;
  logic signed [15:0] a, b;
  // driven by the DUT
  wire                out_valid;
  wire  signed [31:0] p;

  initial begin
    in_valid = 0;
    a = 0;
    b = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  // M2: out_valid is in_valid delayed by 3 clocks (a reset clears it)
  A_LATENCY: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    $past(in_valid, 3) |-> out_valid)
    else $error("A_LATENCY: no out_valid 3 clocks after in_valid");

  A_NO_VALID_WITHOUT_INPUT: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    out_valid |-> $past(in_valid, 3))
    else $error("A_NO_VALID_WITHOUT_INPUT: out_valid without in_valid 3 clocks earlier");

  A_OUTPUT_KNOWN: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    out_valid |-> !$isunknown(p))
    else $error("A_OUTPUT_KNOWN: p is X while out_valid is 1");

  C_VALID: cover property (@(posedge clk) out_valid);
  C_BACK_TO_BACK: cover property (@(posedge clk) out_valid ##1 out_valid ##1 out_valid);

endinterface
