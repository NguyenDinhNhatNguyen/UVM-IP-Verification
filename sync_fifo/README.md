# sync_fifo: synchronous FIFO testbench

UVM testbench for a synchronous FIFO written for this repository (`dut/sync_fifo.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench.

## DUT summary

`DATA_W = 8`, `DEPTH = 16`, first-word fall-through read, synchronous active-high reset. A write when `full` is dropped, a read when `empty` is ignored, and `overflow` and `underflow` pulse for one clock after a dropped access. All rules are in the specification.

## Architecture

```
sf_demo_seq -> sf_driver (reset, then wr_en / wr_data / rd_en per clock) -> sync_fifo
sf_monitor samples every clock -> sf_sb (queue model: flags, count, pulses, read data)
                               -> sf_cov (operation x level cross, pulses, data corners)
fifo_if: SVA A_COUNT_RANGE, A_NOT_FULL_AND_EMPTY, A_FULL_EQ, A_EMPTY_EQ, A_FULL_DROP, A_EMPTY_HOLD,
         A_WRITE_INC, A_READ_DEC, A_BOTH_SAME, A_OVERFLOW_PULSE, A_UNDERFLOW_PULSE
```

The scoreboard keeps a queue as the reference model. At every clock it checks `count`, `full`, `empty`, `overflow` and `underflow` against the model, then applies that clock's write and read and compares the read data.

## Test

`sf_demo_test`: directed fill (first two words are 00 and FF), writes at full, drain, reads at empty, simultaneous write and read at mid level (more than `2 x DEPTH` words, so the pointers wrap), then three random phases (write-heavy, read-heavy, balanced). Plusarg `+NUM_RAND=<n>` sets the random clocks (default 300).

## Run

```
cd sim
./run_questa.sh sf_demo_test
BUG=1 ./run_questa.sh sf_demo_test      # write accepted when full
BUG=2 ./run_questa.sh sf_demo_test      # full one entry early
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `sf_demo_test`, 25 random seeds | all passed: no read mismatch, no flag error, no assertion failure, `cg_fifo` 100% | `results/sf_demo_test.log` (one seed) |
| `BUG=1` | read mismatches, flag errors, assertions `A_COUNT_RANGE`, `A_FULL_DROP`, `A_READ_DEC` fail | `results/sf_demo_test_bug1.log` |
| `BUG=2` | read mismatches, flag errors, assertion `A_FULL_EQ` fails | `results/sf_demo_test_bug2.log` |

## Limits

Only `DEPTH = 16` and `DATA_W = 8` are tested. The reset is applied once at the start (no reset in the middle of traffic). The assertion pass counts were not collected.
