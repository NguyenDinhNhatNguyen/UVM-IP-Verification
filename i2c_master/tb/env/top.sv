//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// clk_rst_if gives an active high reset: wb_rst_i = rst, arst_i = !rst (the DUT parameter ARST_LVL is 0).
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import ic_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  i2c_if     i2c_if0(.clk(clk), .rst(rst));

  i2c_master_top dut0 (
    .wb_clk_i     (clk),
    .wb_rst_i     (rst),
    .arst_i       (!rst),
    .wb_adr_i     (i2c_if0.adr),
    .wb_dat_i     (i2c_if0.dat_i),
    .wb_dat_o     (i2c_if0.dat_o),
    .wb_we_i      (i2c_if0.we),
    .wb_stb_i     (i2c_if0.stb),
    .wb_cyc_i     (i2c_if0.cyc),
    .wb_ack_o     (i2c_if0.ack),
    .wb_inta_o    (i2c_if0.inta),
    .scl_pad_i    (i2c_if0.scl),
    .scl_pad_o    (i2c_if0.scl_pad_o),
    .scl_padoen_o (i2c_if0.scl_padoen),
    .sda_pad_i    (i2c_if0.sda),
    .sda_pad_o    (i2c_if0.sda_pad_o),
    .sda_padoen_o (i2c_if0.sda_padoen)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual i2c_if)::set(null, "*", "I2C_VIF", i2c_if0);
    run_test();
  end

endmodule
