//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import bs_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  bs_if     bs_if0(.clk(clk), .rst(rst));

  barrel_shifter dut0 (
    .clk       (clk),
    .rst       (rst),
    .in_valid  (bs_if0.in_valid),
    .data      (bs_if0.data),
    .amt       (bs_if0.amt),
    .mode      (bs_if0.mode),
    .out_valid (bs_if0.out_valid),
    .result    (bs_if0.result),
    .zero      (bs_if0.zero)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual bs_if)::set(null, "*", "BS_VIF", bs_if0);
    run_test();
  end

endmodule
