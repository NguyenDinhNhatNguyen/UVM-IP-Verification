//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import lf_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  lf_if     lf_if0(.clk(clk), .rst(rst));

  lfsr dut0 (
    .clk  (clk),
    .rst  (rst),
    .load (lf_if0.load),
    .seed (lf_if0.seed),
    .en   (lf_if0.en),
    .taps (lf_if0.taps),
    .q    (lf_if0.q)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual lf_if)::set(null, "*", "LF_VIF", lf_if0);
    run_test();
  end

endmodule
