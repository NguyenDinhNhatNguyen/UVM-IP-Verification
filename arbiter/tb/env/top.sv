//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import ar_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  arb_if     arb_if0(.clk(clk), .rst(rst));

  arbiter dut0 (
    .clk   (clk),
    .rst   (rst),
    .req   (arb_if0.req),
    .grant (arb_if0.grant)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual arb_if)::set(null, "*", "ARB_VIF", arb_if0);
    run_test();
  end

endmodule
