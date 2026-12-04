# uart_fifo: UART with transmit and receive FIFOs testbench

UVM testbench for an 8N1 UART with a 16 byte transmit FIFO, a 16 byte receive FIFO and sticky flags for transmit overflow, receive overflow and framing error, written for this repository (`dut/uart_fifo.sv`, DIV = 8 clocks per bit). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard.

## Architecture

```
uf_demo_seq -> uf_driver (push, pop, clear flags, serial frames on rxd in a background thread) -> uart_fifo
uf_monitor samples every clock -> uf_sb (cycle accurate model of both FIFOs, flags and txd; model-received bytes vs sent bytes; coverage)
uf_if: SVA A_KNOWN, A_TX_FLAGS, A_RX_FLAGS, A_STICKY
```
The scoreboard advances a model one step per clock and compares every output, including `txd`, at every clock. It also checks that the bytes the model received are the bytes the driver sent on `rxd`.

## Test

`uf_demo_test`: reset values, transmit and receive FIFO fill and overflow, sticky flags and their clear, a full receive FIFO, frames with a bad stop bit, pops during receive, a reset in the middle of work, then random operations. Plusarg `+NUM_RAND=<n>` sets the random clocks (default 3000).

## Run

```
cd sim
./run_questa.sh uf_demo_test
BUG=1 ./run_questa.sh uf_demo_test      # clr_flags does not clear rx_ovf
BUG=2 ./run_questa.sh uf_demo_test      # receive FIFO reports full at 15 bytes
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `uf_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): clocks checked 21218, all matched, tx bytes 185, rx bytes 178, frame errors 14 | `results/uf_demo_test.log` |
| `BUG=1`: `rx_ovf` not cleared | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 2343 (clock mismatches) | `results/uf_demo_test_bug1.log` |
| `BUG=2`: full at 15 bytes | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 2113 (clock mismatches) | `results/uf_demo_test_bug2.log` |

All three logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between. The summary line is in the kept end.

## Limits

DIV is fixed at 8, a reset is applied only when the serial lines are idle, the baud rate setting, parity and break detection are not covered. The `rxd` frames are sent at the exact bit time, a baud rate error between sender and receiver is not tested. The assertion pass counts were not collected. Not run on the course server.
