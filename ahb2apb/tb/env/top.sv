//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
// clk_rst_if gives an active high reset, the DUT reset HRESETn is active low.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import ha_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  ha_if     ha_if0(.clk(clk), .rst(rst));

  ahb2apb dut0 (
    .HCLK      (clk),
    .HRESETn   (!rst),
    .HSEL      (ha_if0.HSEL),
    .HADDR     (ha_if0.HADDR),
    .HTRANS    (ha_if0.HTRANS),
    .HWRITE    (ha_if0.HWRITE),
    .HWDATA    (ha_if0.HWDATA),
    .HREADY    (ha_if0.HREADY),
    .HRDATA    (ha_if0.HRDATA),
    .HREADYOUT (ha_if0.HREADYOUT),
    .HRESP     (ha_if0.HRESP),
    .PADDR     (ha_if0.PADDR),
    .PSEL      (ha_if0.PSEL),
    .PENABLE   (ha_if0.PENABLE),
    .PWRITE    (ha_if0.PWRITE),
    .PWDATA    (ha_if0.PWDATA),
    .PRDATA    (ha_if0.PRDATA),
    .PREADY    (ha_if0.PREADY),
    .PSLVERR   (ha_if0.PSLVERR)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual ha_if)::set(null, "*", "HA_VIF", ha_if0);
    run_test();
  end

endmodule
