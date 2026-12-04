//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import db_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  db_if     db_if0(.clk(clk), .rst(rst));

  debouncer dut0 (
    .clk  (clk),
    .rst  (rst),
    .din  (db_if0.din),
    .dout (db_if0.dout),
    .rise (db_if0.rise),
    .fall (db_if0.fall)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual db_if)::set(null, "*", "DB_VIF", db_if0);
    run_test();
  end

endmodule
