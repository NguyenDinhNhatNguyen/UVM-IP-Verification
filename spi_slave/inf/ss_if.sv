//***************************************************************************************************************
// Interface of the SPI slave with assertions for rules S1 and S6 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface ss_if (input logic clk, input logic rst);

  // driven by the testbench (the SPI master model)
  logic       cs_n, sclk, mosi, cpol, cpha;
  logic [7:0] tx_data;
  // driven by the DUT
  wire        miso;
  wire  [7:0] rx_data;
  wire        rx_valid;

  initial begin
    cs_n    = 1;
    sclk    = 0;
    mosi    = 0;
    cpol    = 0;
    cpha    = 0;
    tx_data = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst0, seen_rst;
  always @(posedge clk) begin
    if (rst === 1'b1) seen_rst0 <= 1'b1;
    if (seen_rst0)    seen_rst  <= 1'b1;
  end

  A_RXV_KNOWN: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    !$isunknown(rx_valid))
    else $error("A_RXV_KNOWN: rx_valid is X or Z");

  // S5: rx_valid is a one clock pulse
  A_RXV_ONE: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    rx_valid |=> !rx_valid)
    else $error("A_RXV_ONE: rx_valid is 1 for more than one clock");

  // S6: miso is high impedance while the slave is not selected (after the 3 clock synchronizer delay)
  A_MISO_Z: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (cs_n [*4]) |-> (miso === 1'bz))
    else $error("A_MISO_Z: miso is not high impedance while cs_n is high");

  C_RXV: cover property (@(posedge clk) rx_valid);

endinterface
