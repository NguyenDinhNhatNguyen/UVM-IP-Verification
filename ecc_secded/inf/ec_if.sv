//***************************************************************************************************************
// Interface of the SECDED block with assertions for rules E1, E2, E5, E6 and E7 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface ec_if (input logic clk, input logic rst);

  // driven by the testbench
  logic        in_valid;
  logic        op;
  logic [31:0] data;
  logic [38:0] code;
  // driven by the DUT
  wire         out_valid;
  wire  [38:0] out_code;
  wire  [31:0] out_data;
  wire         sec;
  wire         ded;
  wire  [5:0]  pos;

  initial begin
    in_valid = 0;
    op   = 0;
    data = 0;
    code = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  // E2: out_valid is in_valid delayed by 1 clock (a reset clears it)
  A_LATENCY: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    $past(in_valid, 1) |-> out_valid)
    else $error("A_LATENCY: no out_valid 1 clock after in_valid");

  A_NO_VALID_WITHOUT_INPUT: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    out_valid |-> $past(in_valid, 1))
    else $error("A_NO_VALID_WITHOUT_INPUT: out_valid without in_valid 1 clock earlier");

  A_OUTPUT_KNOWN: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    (out_valid && !$past(op, 1)) |-> !$isunknown(out_code))
    else $error("A_OUTPUT_KNOWN: out_code is X after an encode");

  A_DEC_KNOWN: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid))
    (out_valid && $past(op, 1)) |-> (!$isunknown(sec) && !$isunknown(ded) && !$isunknown(pos)))
    else $error("A_DEC_KNOWN: sec, ded or pos is X after a decode");

  // E5, E6: a decode never reports a corrected and an uncorrectable error together
  A_SEC_DED_EXCL: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid) || $isunknown(sec) || $isunknown(ded))
    (out_valid && $past(op, 1)) |-> !(sec && ded))
    else $error("A_SEC_DED_EXCL: sec and ded are both 1");

  // E5: the corrected index is at most 38, and 0 when nothing was corrected
  A_POS_RANGE: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(out_valid) || $isunknown(sec) || $isunknown(pos))
    (out_valid && $past(op, 1)) |-> (pos <= 6'd38 && (sec || pos == 6'd0)))
    else $error("A_POS_RANGE: pos out of range or not 0 without sec");

  C_VALID: cover property (@(posedge clk) out_valid);
  C_BACK_TO_BACK: cover property (@(posedge clk) out_valid ##1 out_valid ##1 out_valid);

endinterface
