//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import al_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  alu_if     alu_if0(.clk(clk), .rst(rst));

  alu dut0 (
    .clk       (clk),
    .rst       (rst),
    .in_valid  (alu_if0.in_valid),
    .a         (alu_if0.a),
    .b         (alu_if0.b),
    .op        (alu_if0.op),
    .out_valid (alu_if0.out_valid),
    .result    (alu_if0.result),
    .zero      (alu_if0.zero),
    .carry     (alu_if0.carry),
    .ovf       (alu_if0.ovf)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual alu_if)::set(null, "*", "ALU_VIF", alu_if0);
    run_test();
  end

endmodule
