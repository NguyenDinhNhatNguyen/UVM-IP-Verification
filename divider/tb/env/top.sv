//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import dv_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  dv_if     dv_if0(.clk(clk), .rst(rst));

  divider dut0 (
    .clk  (clk),
    .rst  (rst),
    .start    (dv_if0.start),
    .dividend (dv_if0.dividend),
    .divisor  (dv_if0.divisor),
    .busy     (dv_if0.busy),
    .done     (dv_if0.done),
    .quotient (dv_if0.quotient),
    .remainder(dv_if0.remainder),
    .div0     (dv_if0.div0)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual dv_if)::set(null, "*", "DV_VIF", dv_if0);
    run_test();
  end

endmodule
