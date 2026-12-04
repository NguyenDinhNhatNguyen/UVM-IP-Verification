# spi_slave: SPI slave testbench

UVM testbench for an SPI slave with 8 bit bytes, the four modes (CPOL, CPHA), multi byte frames and a tri-state `miso`, written for this repository (`dut/spi_slave.sv`). The slave samples `sclk`, `cs_n` and `mosi` with the system clock (two flops), so `sclk` must be slower than `clk` / 8. The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard.

## Architecture

```
ss_demo_seq -> ss_driver (SPI master model: cs_n, sclk, mosi, cpol, cpha, tx_data) -> spi_slave
ss_monitor: clock process (rx_valid, rx_data every clock) + bus process (decodes mosi and miso bytes from the pins)
   -> ss_sb (miso byte = tx_data, rx_data = mosi byte, rx_valid within 6 clocks, one per byte, coverage)
ss_if: SVA A_RXV_KNOWN, A_RXV_ONE, A_MISO_Z
```
The bus decoder in the monitor uses only the pins and the mode, so the expected bytes do not come from the DUT. The master changes `mosi` one clock after the shift edge, so a slave that samples on the wrong edge reads the old bit.

## Test

`ss_demo_test`: every mode with four half periods, edge byte values, all classes of byte values on both lines, 4 byte and 2 byte frames, frames aborted after 1, 3, 7 and 11 bits, then random frames. Plusarg `+NUM_RAND=<n>` sets the random frames (default 60).

## Run

```
cd sim
./run_questa.sh ss_demo_test
BUG=1 ./run_questa.sh ss_demo_test      # the slave always samples on the leading edge
BUG=2 ./run_questa.sh ss_demo_test      # cpha 0: the first bit on miso is bit 6
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `ss_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): 145 frames, 198 bytes, all `MISO` and `RX` checks matched, `rx_valid` latency at most 4 clocks | `results/ss_demo_test.log` |
| `BUG=1`: sample edge ignores cpha | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 226 (30 `MISO` mismatches, 98 missing and 98 extra `rx_valid`) | `results/ss_demo_test_bug1.log` |
| `BUG=2`: miso byte shifted | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 61 (`MISO` mismatches) | `results/ss_demo_test_bug2.log` |

The first sweep of 15 seeds had 9 seeds below 100 percent coverage (a cross of byte classes that the random frames did not always reach). A directed part was added and the sweep was run again, all 15 seeds passed.

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

One slave on the bus (the `miso` high impedance is checked, a second driver is not modelled). `tx_data`, `cpol` and `cpha` do not change during a frame. A change of `mosi` at the same time as the sample edge is not modelled. The reset is applied only at the start of the run. The assertion pass counts were not collected. Not run on the course server.
