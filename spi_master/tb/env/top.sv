//***************************************************************************************************************
// Top level module. Instantiates the DUT and the interfaces and passes the virtual interface handles
// to the testbench through the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import spi_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;   // active high, DUT reset is active low

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  spi_if     spi_if0(.clk(clk), .rst(rst));

  spi_top dut0 (
    .PCLK       (clk),
    .PRESETN    (!rst),
    .PADDR      (spi_if0.PADDR),
    .PWDATA     (spi_if0.PWDATA),
    .PRDATA     (spi_if0.PRDATA),
    .PSEL       (spi_if0.PSEL),
    .PWRITE     (spi_if0.PWRITE),
    .PENABLE    (spi_if0.PENABLE),
    .PREADY     (spi_if0.PREADY),
    .PSLVERR    (spi_if0.PSLVERR),
    .IRQ        (spi_if0.IRQ),
    .ss_pad_o   (spi_if0.ss_pad_o),
    .sclk_pad_o (spi_if0.sclk_pad_o),
    .mosi_pad_o (spi_if0.mosi_pad_o),
    .miso_pad_i (spi_if0.miso_pad_i)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual spi_if)::set(null, "*", "SPI_VIF", spi_if0);
    run_test();
  end

endmodule
