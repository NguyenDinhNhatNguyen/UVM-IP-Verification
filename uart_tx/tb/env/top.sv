//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// The DUT parameter CLKS_PER_BIT defaults to 2 in the RTL, so it is overridden to 87 here.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import utx_test_pkg::*;

`include "uvm_macros.svh"

module top;

  localparam int CLKS_PER_BIT = 87;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  utx_if utx_if0(.clk(clk), .rst(rst));   // uses the default CLKS_PER_BIT of utx_if (87), keep both equal

  transmitter #(.CLKS_PER_BIT(CLKS_PER_BIT)) dut0 (
    .i_Clock     (clk),
    .i_Tx_DV     (utx_if0.i_Tx_DV),
    .i_Tx_Byte   (utx_if0.i_Tx_Byte),
    .o_Tx_Active (utx_if0.o_Tx_Active),
    .o_Tx_Serial (utx_if0.o_Tx_Serial),
    .o_Tx_Done   (utx_if0.o_Tx_Done)
  );

  initial begin
    uvm_config_db #(virtual utx_if)::set(null, "*", "UTX_VIF", utx_if0);
    run_test();
  end

endmodule
