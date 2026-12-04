//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import cd_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  cd_if     cd_if0(.clk(clk), .rst(rst));

  clk_div dut0 (
    .clk  (clk),
    .rst  (rst),
    .cfg_we  (cd_if0.cfg_we),
    .cfg_div (cd_if0.cfg_div),
    .clk_out (cd_if0.clk_out)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual cd_if)::set(null, "*", "CD_VIF", cd_if0);
    run_test();
  end

endmodule
