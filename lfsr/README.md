# lfsr: 16 bit LFSR testbench

UVM testbench for a 16 bit Fibonacci LFSR with a tap mask input, synchronous reset to 0x0001, load of a seed (seed 0 becomes 0x0001) and an enable, written for this repository (`dut/lfsr.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard.

## Architecture

```
lf_demo_seq -> lf_driver (reset, or one clock of load/seed/en/taps per item) -> lfsr
lf_monitor samples every clock -> lf_sb (reference model, one step per clock, period tracker, coverage)
lf_if: SVA A_Q_KNOWN, A_RESET_VALUE, A_HOLD
```
The scoreboard keeps its own copy of the register and steps it once per clock from the sampled inputs. A second check follows the polynomial 0xB400 and expects the start state to come back after exactly 65535 steps.

## Test

`lf_demo_test`: reset value, hold, loads of several seeds, seed 0, load and enable in the same clock, reset in the middle of a run, a full period of 65535 steps, zero taps, other tap masks, then random clocks. Plusarg `+NUM_RAND=<n>` sets the random clocks (default 400).

## Run

```
cd sim
./run_questa.sh lf_demo_test
BUG=1 ./run_questa.sh lf_demo_test      # seed 0 loads 0
BUG=2 ./run_questa.sh lf_demo_test      # en has priority over load
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `lf_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): clocks checked 66222, matched 66222, mismatched 0, period_ok 1 | `results/lf_demo_test.log` |
| `BUG=1`: seed 0 loads 0 | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 43, mismatched 43 | `results/lf_demo_test_bug1.log` |
| `BUG=2`: en has priority over load | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 353, mismatched 353 | `results/lf_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

One configuration per clock, no stall. The period check covers only the polynomial 0xB400. The assertion pass counts were not collected. Not run on the course server.
