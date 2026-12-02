# spi_master test plan

| ID | Check | Stimulus | Checker |
|---|---|---|---|
| O1 | Tx word appears on `mosi_pad_o`, MSB first | `LSB = 0`, lengths 1 to 128 | `spi_out_sb` |
| O2 | Tx word appears on `mosi_pad_o`, LSB first | `LSB = 1`, lengths 1 to 128 | `spi_out_sb` |
| O3 | `Tx_NEG` selects the edge where `mosi_pad_o` changes | both values | `spi_out_sb` (samples the opposite edge) |
| O4 | Number of `sclk_pad_o` pulses equals the character length | all transfers | `spi_out_sb` bit count |
| O5 | The selected `ss_pad_o` line is low, the others high | one-hot `SS`, `ASS = 1` | `spi_out_sb` (`ss_seen` equals the inverted `SS`) |
| O6 | Transfer completes (`GO_BSY` clears) | all transfers | `spi_driver` timeout fatal |
| I1 | Rx registers hold the word shifted in on `miso_pad_i`, MSB first | `LSB = 0` | `spi_in_sb` |
| I2 | Same, LSB first | `LSB = 1` | `spi_in_sb` |
| I3 | `Rx_NEG` selects the sampling edge | both values | `spi_in_sb` |
| I4 | Only the `char_len` low bits of Rx are compared | all lengths | `spi_in_sb` (mask) |

Directed transfers: lengths 8, 1, 32, 33, 64, 128, 7, 127 with the 8 combinations of `LSB`, `Tx_NEG`, `Rx_NEG`. Then random transfers with `DIVIDER` in 1 to 7.

Bug injection: `dut/bugs/spi_shift_bug.v` swaps the Tx bit order. `spi_out_sb` must report mismatches.
