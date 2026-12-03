//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import cr_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  crc_if     crc_if0(.clk(clk), .rst(rst));

  crc8 dut0 (
    .clk       (clk),
    .rst       (rst),
    .start     (crc_if0.start),
    .in_valid  (crc_if0.in_valid),
    .in_data   (crc_if0.in_data),
    .crc       (crc_if0.crc),
    .crc_valid (crc_if0.crc_valid)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual crc_if)::set(null, "*", "CRC_VIF", crc_if0);
    run_test();
  end

endmodule
