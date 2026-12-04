//***************************************************************************************************************
// Interface of uart_fifo with assertions for rules U1 and U2 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface uf_if (input logic clk, input logic rst);

  // driven by the testbench
  logic       tx_push, rx_pop, clr_flags, rxd;
  logic [7:0] tx_din;
  // driven by the DUT
  wire        tx_full, tx_empty, rx_full, rx_empty, tx_ovf, rx_ovf, frame_err, txd;
  wire  [7:0] rx_dout;

  initial begin
    tx_push   = 0;
    rx_pop    = 0;
    clr_flags = 0;
    rxd       = 1;
    tx_din    = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst0, seen_rst;
  always @(posedge clk) begin
    if (rst === 1'b1) seen_rst0 <= 1'b1;
    if (seen_rst0)    seen_rst  <= 1'b1;
  end

  A_KNOWN: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    !$isunknown({tx_full, tx_empty, rx_full, rx_empty, tx_ovf, rx_ovf, frame_err, txd}))
    else $error("A_KNOWN: a flag or txd is X or Z");

  A_TX_FLAGS: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    !(tx_full && tx_empty))
    else $error("A_TX_FLAGS: tx_full and tx_empty are both 1");

  A_RX_FLAGS: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    !(rx_full && rx_empty))
    else $error("A_RX_FLAGS: rx_full and rx_empty are both 1");

  // U2: a sticky flag stays set until clr_flags
  A_STICKY: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (tx_ovf && !clr_flags) |=> tx_ovf)
    else $error("A_STICKY: tx_ovf dropped without clr_flags");

  C_TXFULL: cover property (@(posedge clk) $rose(tx_full));
  C_RXFULL: cover property (@(posedge clk) $rose(rx_full));

endinterface
