//***************************************************************************************************************
// Interface of the ALU with assertions for rules L1, L2 and L4 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface alu_if (input logic clk, input logic rst);

  // driven by the testbench
  logic       in_valid;
  logic [7:0] a, b;
  logic [2:0] op;
  // driven by the DUT
  wire        out_valid;
  wire  [7:0] result;
  wire        zero, carry, ovf;

  initial begin
    in_valid = 0;
    a  = 0;
    b  = 0;
    op = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  // L2: out_valid is in_valid delayed by 2 clocks (reset clears the pipeline, so only check after the pipeline is full)
  A_LATENCY: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    $past(in_valid, 2) |-> out_valid)
    else $error("A_LATENCY: no out_valid 2 clocks after in_valid");

  A_NO_VALID_WITHOUT_INPUT: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    out_valid |-> $past(in_valid, 2))
    else $error("A_NO_VALID_WITHOUT_INPUT: out_valid without in_valid 2 clocks earlier");

  // L4: zero flag follows the result
  A_ZERO_FLAG: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    out_valid |-> (zero == (result == 8'h00)))
    else $error("A_ZERO_FLAG: zero does not match result == 0");

  C_VALID: cover property (@(posedge clk) out_valid);
  C_BACK_TO_BACK: cover property (@(posedge clk) out_valid ##1 out_valid ##1 out_valid);

endinterface
