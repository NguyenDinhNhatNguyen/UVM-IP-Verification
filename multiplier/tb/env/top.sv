//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import mu_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  mu_if     mu_if0(.clk(clk), .rst(rst));

  multiplier dut0 (
    .clk       (clk),
    .rst       (rst),
    .in_valid  (mu_if0.in_valid),
    .a         (mu_if0.a),
    .b         (mu_if0.b),
    .out_valid (mu_if0.out_valid),
    .p         (mu_if0.p)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual mu_if)::set(null, "*", "MU_VIF", mu_if0);
    run_test();
  end

endmodule
