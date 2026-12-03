//***************************************************************************************************************
// Interface of sync_ram with the assertion for rule S2 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface ram_if (input logic clk);

  // driven by the testbench
  logic       wr_en;
  logic [4:0] wr_addr;
  logic [7:0] wr_data;
  logic       rd_en;
  logic [4:0] rd_addr;
  // driven by the DUT
  wire  [7:0] rd_data;
  wire        rd_valid;

  initial begin
    wr_en   = 0;
    wr_addr = 0;
    wr_data = 0;
    rd_en   = 0;
    rd_addr = 0;
  end

  // the DUT has no reset: rd_valid is unknown before the first clock, so check only after 2 clocks
  bit a1, a2;
  always @(posedge clk) begin a1 <= 1'b1; a2 <= a1; end

  // S2: rd_valid is rd_en one clock later
  A_RVALID: assert property (@(posedge clk) disable iff (!a2 || $isunknown(rd_valid))
    rd_valid == $past(rd_en))
    else $error("A_RVALID: rd_valid is not rd_en delayed by one clock");

  C_READ:  cover property (@(posedge clk) rd_valid);
  C_BOTH:  cover property (@(posedge clk) wr_en && rd_en && wr_addr == rd_addr);

endinterface
