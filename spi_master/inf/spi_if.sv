//***************************************************************************************************************
// Interface for the SPI master DUT (spi_top): APB slave side and SPI pins
//***************************************************************************************************************
`timescale 1ns/1ps

interface spi_if (input logic clk, input logic rst);

  // APB (driven by the testbench)
  logic [4:0]  PADDR;
  logic [31:0] PWDATA;
  logic        PWRITE;
  logic        PSEL;
  logic        PENABLE;
  // APB (driven by the DUT)
  wire  [31:0] PRDATA;
  wire         PREADY;
  wire         PSLVERR;
  wire         IRQ;

  // SPI pins
  wire  [7:0]  ss_pad_o;   // active low
  wire         sclk_pad_o;
  wire         mosi_pad_o;
  logic        miso_pad_i; // driven by the slave model

  initial begin
    PADDR      = 0;
    PWDATA     = 0;
    PWRITE     = 0;
    PSEL       = 0;
    PENABLE    = 0;
    miso_pad_i = 0;
  end

endinterface
