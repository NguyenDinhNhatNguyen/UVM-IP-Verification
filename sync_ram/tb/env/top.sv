//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// clk_rst_if only provides the clock, the RAM has no reset.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import rm_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  ram_if     ram_if0(.clk(clk));

  sync_ram dut0 (
    .clk      (clk),
    .wr_en    (ram_if0.wr_en),
    .wr_addr  (ram_if0.wr_addr),
    .wr_data  (ram_if0.wr_data),
    .rd_en    (ram_if0.rd_en),
    .rd_addr  (ram_if0.rd_addr),
    .rd_data  (ram_if0.rd_data),
    .rd_valid (ram_if0.rd_valid)
  );

  initial begin
    uvm_config_db #(virtual ram_if)::set(null, "*", "RAM_VIF", ram_if0);
    run_test();
  end

endmodule
