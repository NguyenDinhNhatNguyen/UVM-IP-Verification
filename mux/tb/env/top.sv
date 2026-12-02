//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// The DUT module is called `dut`, the same name and ports as the course mux, so the testbench also runs with it.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import mx_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  mux_if     mux_if0(.clk(clk), .rst(rst));

  dut dut0 (
    .in_req    (mux_if0.in_req),
    .in_chan   (mux_if0.in_chan),
    .in_data   (mux_if0.in_data),
    .rst       (rst),
    .clk       (clk),
    .q_full    (mux_if0.q_full),
    .out_chan  (mux_if0.out_chan),
    .out_data0 (mux_if0.out_data0),
    .out_data1 (mux_if0.out_data1),
    .out_data2 (mux_if0.out_data2),
    .out_data3 (mux_if0.out_data3),
    .valid     (mux_if0.valid)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual mux_if)::set(null, "*", "MUX_VIF", mux_if0);
    run_test();
  end

endmodule
