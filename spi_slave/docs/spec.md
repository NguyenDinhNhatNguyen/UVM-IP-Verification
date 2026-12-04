# spi_slave specification

This block was written for this repository. The specification below was written before the testbench.

An SPI slave for frames of 8 bit bytes, all four modes. It is written for one system clock: `sclk`, `cs_n` and `mosi` are inputs that are sampled by the system clock through two flops, so `sclk` must be slower than `clk` / 8.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | System clock |
| `rst` | input | 1 | Synchronous reset, active high |
| `sclk` | input | 1 | SPI clock from the master |
| `cs_n` | input | 1 | Chip select, active low |
| `mosi` | input | 1 | Data from the master |
| `miso` | output | 1 | Data to the master, high impedance while the slave is not selected |
| `cpol` | input | 1 | Idle level of `sclk`. Static while `cs_n` is low |
| `cpha` | input | 1 | Phase. Static while `cs_n` is low |
| `tx_data` | input | 8 | Byte sent to the master. Static while `cs_n` is low |
| `rx_data` | output | 8 | Last byte received |
| `rx_valid` | output | 1 | One clock pulse when a byte is complete |

## Modes

The leading edge is the first edge of `sclk` after idle, the trailing edge is the second one. With `cpol` = 0 the leading edge is rising, with `cpol` = 1 it is falling.

| `cpha` | The master and the slave sample | They change `mosi` and `miso` |
|---|---|---|
| 0 | on the leading edge | on the trailing edge. The first bit is already on `miso` when `cs_n` goes low |
| 1 | on the trailing edge | on the leading edge. The first bit appears at the first leading edge |

## Behavior

| Rule | Description |
|---|---|
| S1 | After reset the slave is idle, `rx_valid` is 0, `miso` is high impedance |
| S2 | A frame starts when `cs_n` goes low and ends when it goes high. The bit counter is cleared at the start |
| S3 | Bytes are sent and received most significant bit first. The slave samples `mosi` on the sample edge of the mode and presents the bits of `tx_data` on `miso` as in the table. `miso` shows `tx_data[7]` first |
| S4 | After the 8th sample edge the byte on `mosi` is in `rx_data`. A frame can have several bytes: after each byte the bit counter restarts and `tx_data` is sent again |
| S5 | `rx_valid` is 1 for one clock, no later than 6 system clocks after the 8th sample edge. It is not 1 at any other time |
| S6 | `miso` is high impedance while `cs_n` is high (from 3 system clocks after `cs_n` goes high) |
| S7 | If `cs_n` goes high in the middle of a byte, the partial byte is dropped, there is no `rx_valid` for it, and the next frame starts clean |

`rx_data` while `rx_valid` = 0 is not checked. The values of `miso` after the last bit of a frame are not specified. Not modelled: a change of `mosi` at the same time as the sample edge, a `sclk` as fast as `clk` / 8 or faster.
