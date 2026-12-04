//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// clk_rst_if gives an active high reset, the DUT reset PRESETn is active low.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import br_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  br_if     br_if0(.clk(clk), .rst(rst));

  apb2wb dut0 (
    .PCLK     (clk),
    .PRESETn  (!rst),
    .PADDR    (br_if0.PADDR),
    .PSEL     (br_if0.PSEL),
    .PENABLE  (br_if0.PENABLE),
    .PWRITE   (br_if0.PWRITE),
    .PWDATA   (br_if0.PWDATA),
    .PSTRB    (br_if0.PSTRB),
    .PRDATA   (br_if0.PRDATA),
    .PREADY   (br_if0.PREADY),
    .PSLVERR  (br_if0.PSLVERR),
    .wb_adr   (br_if0.wb_adr),
    .wb_dat_o (br_if0.wb_dat_o),
    .wb_sel   (br_if0.wb_sel),
    .wb_we    (br_if0.wb_we),
    .wb_cyc   (br_if0.wb_cyc),
    .wb_stb   (br_if0.wb_stb),
    .wb_dat_i (br_if0.wb_dat_i),
    .wb_ack   (br_if0.wb_ack),
    .wb_err   (br_if0.wb_err)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual br_if)::set(null, "*", "BR_VIF", br_if0);
    run_test();
  end

endmodule
