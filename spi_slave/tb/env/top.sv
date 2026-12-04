//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import ss_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  ss_if     ss_if0(.clk(clk), .rst(rst));

  spi_slave dut0 (
    .clk      (clk),
    .rst      (rst),
    .sclk     (ss_if0.sclk),
    .cs_n     (ss_if0.cs_n),
    .mosi     (ss_if0.mosi),
    .miso     (ss_if0.miso),
    .cpol     (ss_if0.cpol),
    .cpha     (ss_if0.cpha),
    .tx_data  (ss_if0.tx_data),
    .rx_data  (ss_if0.rx_data),
    .rx_valid (ss_if0.rx_valid)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual ss_if)::set(null, "*", "SS_VIF", ss_if0);
    run_test();
  end

endmodule
