# spi_master: SPI master testbench

UVM testbench for the OpenCores SPI Master core (`dut/spi_top.v`) with an APB slave interface. It checks the outbound path (Tx registers to `mosi_pad_o`) and the inbound path (`miso_pad_i` to Rx registers).

## DUT facts used by the testbench

| Item | Value |
|---|---|
| Top | `spi_top`: `PCLK`, `PRESETN` (active low), `PADDR[4:0]`, `PWDATA`, `PRDATA`, `PSEL`, `PWRITE`, `PENABLE`, `PREADY`, `PSLVERR`, `IRQ`, `ss_pad_o[7:0]`, `sclk_pad_o`, `mosi_pad_o`, `miso_pad_i` |
| Registers | `PADDR[4:2]`: 0 to 3 Tx or Rx, 4 CTRL, 5 DIVIDER, 6 SS |
| Character length | `SPI_MAX_CHAR_128` is enabled, so 1 to 128 bits (`CHAR_LEN = 0` means 128) |
| APB | one wait state per access (`PREADY <= PSEL & PENABLE & ~PREADY`) |
| Writes | ignored while a transfer is in progress |
| `ss_pad_o` | active low, with `ASS = 1` it is low only during a transfer |

## Architecture

```
spi_demo_seq -> spi_driver (APB master) -> spi_top -> mosi_pad_o -> spi_slave_monitor -> spi_out_sb
                     |  slave_ap -> spi_slave_driver -> miso_pad_i
                     |  in_ap (Rx read back) -> spi_in_sb
```

| Step | Message in the log |
|---|---|
| Stimulus | `STIMULUS xfer #n` (configuration and data) |
| Slave model | `DRIVE miso xfer #n` |
| Capture | `CAPTURE actual xfer #n` (sclk edges seen) |
| Outbound check | `OUTBOUND xfer #n: EXPECTED ... ACTUAL ...`, `MATCHED` or `MISMATCHED` |
| Inbound check | `READ xfer #n`, `INBOUND xfer #n: EXPECTED Rx ... ACTUAL Rx ...`, `MATCHED` or `MISMATCHED` |

The monitor samples `mosi_pad_o` at both clock edges. The scoreboard uses the edge opposite to the edge where `Tx_NEG` changes `mosi_pad_o`.

## Test

`spi_demo_test` sends 8 directed transfers (lengths 8, 1, 32, 33, 64, 128, 7, 127 with all 8 combinations of `LSB`, `Tx_NEG`, `Rx_NEG`), then 20 random transfers (`DIVIDER` 1 to 7, one-hot `SS`).

Plusargs: `+NUM_XFER=<n>` random transfers, `+INBOUND=0` disables the inbound path.

## Run

```
cd sim
./run_questa.sh spi_demo_test
./run_questa.sh spi_demo_test +NUM_XFER=40
BUG=1 ./run_questa.sh spi_demo_test     # Tx bit order swapped in spi_shift
```

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `spi_demo_test` | outbound 28/28, inbound 28/28, `UVM_ERROR` 0 | `results/spi_demo_test.log` |
| `spi_demo_test` with bug | outbound 1 matched and 27 mismatched, `UVM_ERROR` 27 | `results/spi_demo_test_bug.log` |

## Spec versus RTL

`PADDR` is 32 bit in the spec (rev 0.7) and 5 bit in `spi_top.v`. The reset is `PRESETn` in the spec and `PRESETN` in the RTL. The spec says up to 64 bits per transfer, the RTL is configured for 128. `IRQ` and `PSLVERR` are in the RTL and not in the spec port table.

## Not covered

No functional coverage model, no APB assertions, no `IRQ` or `IE` test, no `CTRL.ASS = 0` test, no `DIVIDER = 0` test, no write-while-busy test, no reset value test.
