# multiplier: 16 x 16 signed multiplier testbench

UVM testbench for a 16 x 16 signed multiplier with 3 pipeline stages, written for this repository (`dut/multiplier.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard.

## Architecture

```
mu_demo_seq -> mu_driver (reset, one operation or idle clock per item) -> multiplier
mu_monitor samples every clock -> mu_sb (reference product, 3 clock delay line, coverage)
mu_if: SVA A_LATENCY, A_NO_VALID_WITHOUT_INPUT, A_OUTPUT_KNOWN
```
The scoreboard computes the expected product in a 64 bit variable from the sign extended operands, a different path from the 16 bit signed multiply of the RTL. It compares `p` 3 clocks after the operation and checks `out_valid` at every clock.

## Test

`mu_demo_test`: all 36 pairs of the edge values 0, 1, -1, -32768, 32767, 1234 back to back, the four sign combinations, single operations with idle clocks, then random operations at two valid densities. Plusarg `+NUM_RAND=<n>` sets the random clocks (default 400).

## Run

```
cd sim
./run_questa.sh mu_demo_test
BUG=1 ./run_questa.sh mu_demo_test      # two negative operands are multiplied as unsigned
BUG=2 ./run_questa.sh mu_demo_test      # bit 31 of the product is lost
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `mu_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): results 328, matched 328, mismatched 0 | `results/mu_demo_test.log` |
| `BUG=1`: negative * negative as unsigned | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 233, matched 95, mismatched 233 | `results/mu_demo_test_bug1.log` |
| `BUG=2`: bit 31 lost | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 154, matched 174, mismatched 154 | `results/mu_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

The reset is applied only at the start of the run, so the pipeline flush of rule M1 is not tested. The assertion pass counts were not collected. Not run on the course server.
