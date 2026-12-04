# uart_fifo specification

This block was written for this repository. The specification below was written before the testbench.

A UART with 8 data bits, no parity, 1 stop bit (8N1), a 16 byte transmit FIFO and a 16 byte receive FIFO. One bit lasts DIV system clocks (DIV = 8 in all runs, a parameter of the RTL). The FIFOs are used through simple push and pop pins.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | System clock |
| `rst` | input | 1 | Synchronous reset, active high |
| `tx_push` | input | 1 | Put `tx_din` into the transmit FIFO |
| `tx_din` | input | 8 | Byte to send |
| `tx_full`, `tx_empty` | output | 1 | State of the transmit FIFO (not counting the byte being sent) |
| `rx_pop` | input | 1 | Remove the head of the receive FIFO |
| `rx_dout` | output | 8 | Head of the receive FIFO, valid while `rx_empty` = 0 |
| `rx_full`, `rx_empty` | output | 1 | State of the receive FIFO |
| `clr_flags` | input | 1 | Clear the sticky flags |
| `tx_ovf` | output | 1 | Sticky: a push was made while the transmit FIFO was full |
| `rx_ovf` | output | 1 | Sticky: a byte was received while the receive FIFO was full |
| `frame_err` | output | 1 | Sticky: a frame with a stop bit of 0 was received |
| `rxd` | input | 1 | Serial input, idle 1 |
| `txd` | output | 1 | Serial output, idle 1 |

All outputs are register outputs (or a read of a register): a change made at a clock edge is visible after that edge. A "sample" is the value seen at a rising edge, before the edge. All decisions at an edge use the state before the edge.

## Behavior

| Rule | Description |
|---|---|
| U1 | After reset both FIFOs are empty, the flags are 0, `txd` is 1, the transmitter and the receiver are idle |
| U2 | `tx_push` with `tx_full` = 0 stores `tx_din` at the clock edge. With `tx_full` = 1 the byte is dropped and `tx_ovf` is set. The sticky flags stay set until `clr_flags` is 1 at a clock edge. If a new event of the same flag happens at that edge, the flag stays set |
| U3 | The transmitter takes the oldest byte from the transmit FIFO at an edge where it is idle, or where it ends the stop bit, and the FIFO is not empty. At that edge `txd` goes to 0 (start bit). Then 8 data bits, least significant first, then the stop bit 1. Every bit lasts exactly DIV clocks. When the FIFO is empty, `txd` stays 1 |
| U4 | The receiver is armed at reset and whenever `rxd` is seen high while idle. It starts when it is armed and the synchronized `rxd` is 0. `rxd` passes through two flops. It checks the start bit again at its middle (DIV / 2 clocks later): if `rxd` is high it was a glitch and the receiver goes idle. It samples the 8 data bits and the stop bit at the middle of each bit, DIV clocks apart |
| U5 | If the stop bit is 1, the byte is pushed into the receive FIFO at the stop sample edge if `rx_full` = 0. If `rx_full` = 1 the byte is dropped and `rx_ovf` is set. If the stop bit is 0, the byte is dropped, `frame_err` is set, and the receiver is not armed again until `rxd` has been seen high |
| U6 | `rx_pop` with `rx_empty` = 0 removes the head at the clock edge, with `rx_empty` = 1 it does nothing. A push and a pop at the same edge both happen. At a full FIFO the push is still dropped, a pop at the same edge does not make room |
| U7 | `tx_full` is 1 with 16 bytes in the transmit FIFO, `tx_empty` with 0 bytes. `rx_full` and `rx_empty` are the same for the receive FIFO |
| U8 | Bytes leave the receive FIFO in the order they were received, and the transmitter sends bytes in the order they were pushed |

A reset in the tests is applied only when the serial lines are idle. The baud rate, parity and break detection are not covered.
