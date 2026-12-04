//***************************************************************************************************************
// Interface of i2c_master_top: Wishbone side (driven by the testbench), open-drain I2C bus and assertions.
// The bus nets are tri1 (pull-up). The DUT pulls a line low with its pad output enable (active low),
// the slave model pulls it low with scl_slv_low / sda_slv_low.
//***************************************************************************************************************
`timescale 1ns/1ps

interface i2c_if (input logic clk, input logic rst);

  // Wishbone, driven by the testbench
  logic [2:0] adr;
  logic [7:0] dat_i;
  logic       we, stb, cyc;
  // Wishbone, driven by the DUT
  wire  [7:0] dat_o;
  wire        ack, inta;
  // pad signals of the DUT
  wire        scl_padoen, sda_padoen, scl_pad_o, sda_pad_o;
  // bus
  tri1        scl, sda;
  logic       scl_slv_low, sda_slv_low;

  assign scl = (scl_padoen === 1'b0) ? 1'b0 : 1'bz;
  assign sda = (sda_padoen === 1'b0) ? 1'b0 : 1'bz;
  assign scl = scl_slv_low ? 1'b0 : 1'bz;
  assign sda = sda_slv_low ? 1'b0 : 1'bz;

  initial begin
    adr = 0; dat_i = 0; we = 0; stb = 0; cyc = 0;
    scl_slv_low = 0; sda_slv_low = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  A_ACK_ONE_CLOCK: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(ack))
    ack |=> !ack)
    else $error("A_ACK_ONE_CLOCK: wb_ack_o is high for more than one clock");

  A_ACK_NEEDS_STB: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(ack))
    ack |-> $past(stb && cyc))
    else $error("A_ACK_NEEDS_STB: wb_ack_o without a strobe in the previous clock");

  A_PAD_OUT_LOW: assert property (@(posedge clk) disable iff (rst || !seen_rst)
    scl_pad_o === 1'b0 && sda_pad_o === 1'b0)
    else $error("A_PAD_OUT_LOW: scl_pad_o or sda_pad_o is not constant 0 (open-drain use)");

  A_OUTPUTS_KNOWN: assert property (@(posedge clk) disable iff (rst || !seen_rst)
    !$isunknown(ack) && !$isunknown(inta) && !$isunknown(scl_padoen) && !$isunknown(sda_padoen))
    else $error("A_OUTPUTS_KNOWN: wb_ack_o, wb_inta_o or a pad output enable is X or Z");

  C_ACK:   cover property (@(posedge clk) $rose(ack));
  C_INTA:  cover property (@(posedge clk) $rose(inta));

endinterface
