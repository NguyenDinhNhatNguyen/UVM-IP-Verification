//***************************************************************************************************************
// Interface of the mux (module `dut`) with assertions for the rules of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface mux_if (input logic clk, input logic rst);

  // driven by the testbench
  logic        in_req;
  logic [1:0]  in_chan;
  logic [31:0] in_data;
  // driven by the DUT
  wire         q_full;
  wire         valid;
  wire  [1:0]  out_chan;
  wire  [7:0]  out_data0, out_data1, out_data2, out_data3;

  initial begin
    in_req  = 0;
    in_chan = 0;
    in_data = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  // the testbench never raises in_req while q_full is 1
  A_NO_REQ_WHEN_FULL: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(q_full))
    !(in_req && q_full))
    else $error("A_NO_REQ_WHEN_FULL: in_req raised while q_full is 1");

  A_VALID_KNOWN: assert property (@(posedge clk) disable iff (rst || !seen_rst)
    !$isunknown(valid) && !$isunknown(q_full))
    else $error("A_VALID_KNOWN: valid or q_full is X or Z");

  // M6: a valid run lasts at least 4 clocks (the run length multiple of 4 is checked in mx_sb)
  A_VALID_RUN: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(valid))
    $rose(valid) |-> valid [*4])
    else $error("A_VALID_RUN: valid is shorter than 4 clocks");

  // M5: bytes appear on the line of out_chan only
  A_ONE_LINE: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(valid))
    valid |-> (out_data0 == 0 || out_chan == 2'd0) && (out_data1 == 0 || out_chan == 2'd1) &&
              (out_data2 == 0 || out_chan == 2'd2) && (out_data3 == 0 || out_chan == 2'd3))
    else $error("A_ONE_LINE: a byte is on a line that is not the channel of the word");

  C_FULL:  cover property (@(posedge clk) q_full);
  C_VALID: cover property (@(posedge clk) $rose(valid));

endinterface
