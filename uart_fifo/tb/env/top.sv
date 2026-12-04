//***************************************************************************************************************
// Top level module: DUT, interface and virtual interface handles in the config db.
//***************************************************************************************************************
`timescale 1ns/1ps

import uvm_pkg::*;
import uf_test_pkg::*;

`include "uvm_macros.svh"

module top;

  wire clk;
  wire rst;

  clk_rst_if clk_rst_if0(.clk(clk), .rst(rst));
  uf_if     uf_if0(.clk(clk), .rst(rst));

  uart_fifo dut0 (
    .clk       (clk),
    .rst       (rst),
    .tx_push   (uf_if0.tx_push),
    .tx_din    (uf_if0.tx_din),
    .tx_full   (uf_if0.tx_full),
    .tx_empty  (uf_if0.tx_empty),
    .rx_pop    (uf_if0.rx_pop),
    .rx_dout   (uf_if0.rx_dout),
    .rx_full   (uf_if0.rx_full),
    .rx_empty  (uf_if0.rx_empty),
    .clr_flags (uf_if0.clr_flags),
    .tx_ovf    (uf_if0.tx_ovf),
    .rx_ovf    (uf_if0.rx_ovf),
    .frame_err (uf_if0.frame_err),
    .rxd       (uf_if0.rxd),
    .txd       (uf_if0.txd)
  );

  initial begin
    uvm_config_db #(virtual clk_rst_if)::set(null, "*", "CLK_RST_VIF", clk_rst_if0);
    uvm_config_db #(virtual uf_if)::set(null, "*", "UF_VIF", uf_if0);
    run_test();
  end

endmodule
