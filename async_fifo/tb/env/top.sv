//***************************************************************************************************************
// Top level module: DUT, interface (which generates the two clocks) and the virtual interface handle in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import af_test_pkg::*;

`include "uvm_macros.svh"

module top;

  afifo_if afifo_if0();

  async_fifo #(.DATA_W(8), .ADDR_W(4)) dut0 (
    .wr_clk   (afifo_if0.wr_clk),
    .wr_rst_n (afifo_if0.wr_rst_n),
    .wr_en    (afifo_if0.wr_en),
    .wr_data  (afifo_if0.wr_data),
    .full     (afifo_if0.full),
    .rd_clk   (afifo_if0.rd_clk),
    .rd_rst_n (afifo_if0.rd_rst_n),
    .rd_en    (afifo_if0.rd_en),
    .rd_data  (afifo_if0.rd_data),
    .empty    (afifo_if0.empty)
  );

  initial begin
    uvm_config_db #(virtual afifo_if)::set(null, "*", "AFIFO_VIF", afifo_if0);
    run_test();
  end

endmodule
