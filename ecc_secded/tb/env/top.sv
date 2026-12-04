//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import ec_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  ec_if     ec_if0(.clk(clk), .rst(rst));

  ecc_secded dut0 (
    .clk       (clk),
    .rst       (rst),
    .in_valid  (ec_if0.in_valid),
    .op        (ec_if0.op),
    .data      (ec_if0.data),
    .code      (ec_if0.code),
    .out_valid (ec_if0.out_valid),
    .out_code  (ec_if0.out_code),
    .out_data  (ec_if0.out_data),
    .sec       (ec_if0.sec),
    .ded       (ec_if0.ded),
    .pos       (ec_if0.pos)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual ec_if)::set(null, "*", "EC_VIF", ec_if0);
    run_test();
  end

endmodule
