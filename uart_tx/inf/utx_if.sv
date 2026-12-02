//***************************************************************************************************************
// Interface of the UART transmitter with the timing assertions.
// Timing rules come from dut/transmitter.v: every bit lasts CLKS_PER_BIT clocks, o_Tx_Active is high for
// 10 bit times, o_Tx_Done is high for 2 clocks after the frame, and the line falls 2 clocks after i_Tx_DV.
//***************************************************************************************************************
`timescale 1ns/1ps

interface utx_if #(parameter int CLKS_PER_BIT = 87) (input logic clk, input logic rst);

  logic       i_Tx_DV;
  logic [7:0] i_Tx_Byte;
  wire        o_Tx_Active;
  wire        o_Tx_Serial;
  wire        o_Tx_Done;

  initial begin
    i_Tx_DV   = 0;
    i_Tx_Byte = 0;
  end

  localparam int N = CLKS_PER_BIT;

  // The line is high whenever the transmitter is not active
  A_IDLE_HIGH: assert property (@(posedge clk)
    (!o_Tx_Active && !$isunknown(o_Tx_Serial)) |-> o_Tx_Serial)
    else $error("A_IDLE_HIGH: o_Tx_Serial low while o_Tx_Active is low");

  // Every bit lasts CLKS_PER_BIT clocks: a low run and a high run are never shorter
  A_LOW_WIDTH: assert property (@(posedge clk)
    (!$isunknown($past(o_Tx_Serial)) && $fell(o_Tx_Serial)) |-> !o_Tx_Serial [*N])
    else $error("A_LOW_WIDTH: low run shorter than one bit time");

  A_HIGH_WIDTH: assert property (@(posedge clk)
    (!$isunknown($past(o_Tx_Serial)) && $rose(o_Tx_Serial)) |-> o_Tx_Serial [*N])
    else $error("A_HIGH_WIDTH: high run shorter than one bit time");

  // The start bit begins 2 clocks after i_Tx_DV when the transmitter is idle
  A_START_LATENCY: assert property (@(posedge clk)
    (i_Tx_DV && !o_Tx_Active && !o_Tx_Done) |-> ##2 !o_Tx_Serial)
    else $error("A_START_LATENCY: start bit not 2 clocks after i_Tx_DV");

  // o_Tx_Active stays high for exactly 10 bit times
  A_ACTIVE_LEN: assert property (@(posedge clk)
    $rose(o_Tx_Active) |-> o_Tx_Active [*(10*N)] ##1 !o_Tx_Active)
    else $error("A_ACTIVE_LEN: o_Tx_Active not high for exactly 10 bit times");

  // o_Tx_Done is a 2 clock pulse and never overlaps o_Tx_Active
  A_DONE_PULSE: assert property (@(posedge clk)
    $rose(o_Tx_Done) |-> o_Tx_Done [*2] ##1 !o_Tx_Done)
    else $error("A_DONE_PULSE: o_Tx_Done is not a 2 clock pulse");

  A_NO_DONE_WHILE_ACTIVE: assert property (@(posedge clk)
    o_Tx_Active |-> !o_Tx_Done)
    else $error("A_NO_DONE_WHILE_ACTIVE: o_Tx_Done high while o_Tx_Active is high");

  C_FRAME:   cover property (@(posedge clk) $rose(o_Tx_Active));
  C_DONE:    cover property (@(posedge clk) $rose(o_Tx_Done));
  C_DV_BUSY: cover property (@(posedge clk) i_Tx_DV && o_Tx_Active);

endinterface
