//***************************************************************************************************************
// Interface of crc8 with assertions for rules C2, C5 and C6 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface crc_if (input logic clk, input logic rst);

  // driven by the testbench
  logic       start;
  logic       in_valid;
  logic [7:0] in_data;
  // driven by the DUT
  wire  [7:0] crc;
  wire        crc_valid;

  initial begin
    start    = 0;
    in_valid = 0;
    in_data  = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  A_VALID_DELAY: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(crc_valid))
    crc_valid == $past(in_valid))
    else $error("A_VALID_DELAY: crc_valid is not in_valid delayed by one clock");

  A_HOLD: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(crc))
    (!in_valid && !start) |=> $stable(crc))
    else $error("A_HOLD: crc changed while idle");

  A_START_CLEAR: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(crc))
    (start && !in_valid) |=> crc == 8'h00)
    else $error("A_START_CLEAR: start alone did not clear crc");

  C_BYTE:  cover property (@(posedge clk) in_valid);
  C_START: cover property (@(posedge clk) start && in_valid);

endinterface
