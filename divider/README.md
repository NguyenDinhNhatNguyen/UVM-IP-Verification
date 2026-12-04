# divider: 16 bit unsigned divider testbench

UVM testbench for a 16 bit unsigned divider that takes 16 clocks per division (restoring algorithm) and flags a division by zero, written for this repository (`dut/divider.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard.

## Architecture

```
dv_demo_seq -> dv_driver (reset, or one clock of start/dividend/divisor per item) -> divider
dv_monitor samples every clock -> dv_sb (reference model, 16 busy clocks, result by / and %, coverage)
dv_if: SVA A_KNOWN, A_NOT_BOTH, A_DONE_ONE, A_LATENCY, A_DIV0
```
The scoreboard follows `busy` and `done` clock by clock. When `done` is 1 it compares `quotient`, `remainder` and `div0` with the SystemVerilog operators `/` and `%`, a different method from the shift-subtract loop of the RTL.

## Test

`dv_demo_test`: simple divisions, all 100 pairs of ten edge values back to back, division by zero followed by a normal division, start held while busy, reset in the middle of a division, then random operations with random gaps. Plusarg `+NUM_RAND=<n>` sets the random operations (default 150).

## Run

```
cd sim
./run_questa.sh dv_demo_test
BUG=1 ./run_questa.sh dv_demo_test      # equal partial remainder is not subtracted
BUG=2 ./run_questa.sh dv_demo_test      # div0 is not cleared by a normal division
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `dv_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): clocks checked 4322, results 225, mismatched 0 | `results/dv_demo_test.log` |
| `BUG=1`: equal partial remainder is not subtracted | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 75 | `results/dv_demo_test_bug1.log` |
| `BUG=2`: div0 is not cleared | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 157 | `results/dv_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

Unsigned only. The latency assertions skip a start in the clock right after a reset sample, the scoreboard still checks it. The assertion pass counts were not collected. Not run on the course server.
