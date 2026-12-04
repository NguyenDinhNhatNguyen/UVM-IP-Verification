//***************************************************************************************************************
// Top level module: DUT and interface (which generates the two clocks and the resets), virtual interface handle in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import ch_test_pkg::*;

`include "uvm_macros.svh"

module top;

  ch_if ch_if0();

  cdc_handshake dut0 (
    .src_clk   (ch_if0.src_clk),
    .src_rst_n (ch_if0.src_rst_n),
    .src_valid (ch_if0.src_valid),
    .src_data  (ch_if0.src_data),
    .src_ready (ch_if0.src_ready),
    .dst_clk   (ch_if0.dst_clk),
    .dst_rst_n (ch_if0.dst_rst_n),
    .dst_valid (ch_if0.dst_valid),
    .dst_data  (ch_if0.dst_data)
  );

  initial begin
    uvm_config_db #(virtual ch_if)::set(null, "*", "CH_VIF", ch_if0);
    run_test();
  end

endmodule
