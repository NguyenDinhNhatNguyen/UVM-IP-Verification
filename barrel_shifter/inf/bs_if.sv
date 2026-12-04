//***************************************************************************************************************
// Interface of the barrel shifter with assertions for rules B1, B2, B3 and B4 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface bs_if (input logic clk, input logic rst);

  // driven by the testbench
  logic        in_valid;
  logic [31:0] data;
  logic [4:0]  amt;
  logic [1:0]  mode;
  // driven by the DUT
  wire         out_valid;
  wire  [31:0] result;
  wire         zero;

  initial begin
    in_valid = 0;
    data = 0;
    amt  = 0;
    mode = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  // B2: out_valid is in_valid delayed by 1 clock (a reset clears it)
  A_LATENCY: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    $past(in_valid, 1) |-> out_valid)
    else $error("A_LATENCY: no out_valid 1 clock after in_valid");

  A_NO_VALID_WITHOUT_INPUT: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    out_valid |-> $past(in_valid, 1))
    else $error("A_NO_VALID_WITHOUT_INPUT: out_valid without in_valid 1 clock earlier");

  // B4: zero flag follows the result
  A_ZERO_FLAG: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    out_valid |-> (zero == (result == 32'h0)))
    else $error("A_ZERO_FLAG: zero does not match result == 0");

  A_OUTPUT_KNOWN: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    out_valid |-> (!$isunknown(result) && !$isunknown(zero)))
    else $error("A_OUTPUT_KNOWN: result or zero is X while out_valid is 1");

  C_VALID: cover property (@(posedge clk) out_valid);
  C_BACK_TO_BACK: cover property (@(posedge clk) out_valid ##1 out_valid ##1 out_valid);

endinterface
