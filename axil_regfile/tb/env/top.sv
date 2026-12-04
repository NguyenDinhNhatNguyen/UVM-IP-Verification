//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import ax_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  ax_if     ax_if0(.clk(clk), .rst(rst));

  axil_regfile dut0 (
    .clk (clk),
    .rst (rst),
    .awaddr (ax_if0.awaddr),
    .awvalid (ax_if0.awvalid),
    .awready (ax_if0.awready),
    .wdata (ax_if0.wdata),
    .wstrb (ax_if0.wstrb),
    .wvalid (ax_if0.wvalid),
    .wready (ax_if0.wready),
    .bresp (ax_if0.bresp),
    .bvalid (ax_if0.bvalid),
    .bready (ax_if0.bready),
    .araddr (ax_if0.araddr),
    .arvalid (ax_if0.arvalid),
    .arready (ax_if0.arready),
    .rdata (ax_if0.rdata),
    .rresp (ax_if0.rresp),
    .rvalid (ax_if0.rvalid),
    .rready (ax_if0.rready)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual ax_if)::set(null, "*", "AX_VIF", ax_if0);
    run_test();
  end

endmodule
