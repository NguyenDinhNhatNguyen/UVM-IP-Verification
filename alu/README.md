# alu: 8 bit ALU testbench

UVM testbench for an 8 bit ALU with 8 operations and a 2 stage pipeline, written for this repository (`dut/alu.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench.

## Architecture

```
al_demo_seq -> al_driver (reset, one operation or idle clock per item) -> alu
al_monitor samples every clock -> al_sb (reference function + 2 clock delay line, coverage cg_alu)
alu_if: SVA A_LATENCY, A_NO_VALID_WITHOUT_INPUT, A_ZERO_FLAG
```
The reference function is written from the table of the specification with 16 bit arithmetic, and the overflow flags are computed with integers, so it is not a copy of the RTL.

## Test

`al_demo_test`: every operation on corner operands (00, 01, 7F, 80, FF), back to back, shift amounts 0 to 7, single operations with idle clocks that carry garbage operands, then random operations in two valid densities. Plusarg `+NUM_RAND=<n>` sets the random clocks (default 400).

## Run

```
cd sim
./run_questa.sh al_demo_test
BUG=1 ./run_questa.sh al_demo_test      # ADD carry flag wrong
BUG=2 ./run_questa.sh al_demo_test      # SUB overflow flag wrong
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `al_demo_test`, 20 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log: results 515, matched 515, mismatched 0, cg alu 100.0% | `results/al_demo_test.log` |
| `BUG=1`: ADD carry is `a[7] & b[7]` | bug caught: `UVM_ERROR` 16, mismatched 16 | `results/al_demo_test_bug1.log` |
| `BUG=2`: SUB overflow uses the ADD formula | bug caught: `UVM_ERROR` 29, mismatched 29 | `results/al_demo_test_bug2.log` |

## Limits

Results and flags while `out_valid` is 0 are not checked. No reset in the middle of traffic. The assertion pass counts were not collected.
