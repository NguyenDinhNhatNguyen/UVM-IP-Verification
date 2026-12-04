# clk_div: clock divider testbench

UVM testbench for a clock divider with a ratio of 2 to 255, a duty cycle of 50 percent also for odd ratios (the output changes on the falling edge of `clk` too) and a one register interface, written for this repository (`dut/clk_div.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard.

The testbench found one real bug in my first RTL: for the ratio 255 the high time `(d + 1) >> 1` overflowed 8 bits. It was fixed before the runs below.

## Architecture

```
cd_demo_seq -> cd_driver (reset, or one clock of cfg_we/cfg_div per item) -> clk_div
cd_monitor samples at every rising and falling edge of clk -> cd_sb (reference model, period and high time measurement, coverage)
cd_if: SVA A_KNOWN
```
The scoreboard has two checks. The first is a model of the ratio register, the counter and the two flops of the odd ratio, compared with `clk_out` at every clock edge. The second measures, in half clocks, the time from rising edge to rising edge (expected 2 * D) and the high time (expected D), without using the model of the counter.

## Test

`cd_demo_test`: ratios 0 to 20, large ratios (33 to 255), writes in the middle of a phase, reset in the middle of a run, then random writes. Plusarg `+NUM_RAND=<n>` sets the random writes (default 200).

## Run

```
cd sim
./run_questa.sh cd_demo_test
BUG=1 ./run_questa.sh cd_demo_test      # odd ratio: duty is not 50 percent
BUG=2 ./run_questa.sh cd_demo_test      # a write does not restart the counter
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `cd_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): edges checked 22104, mismatched 0, periods ok 450, high times ok 525 | `results/cd_demo_test.log` |
| `BUG=1`: odd ratio duty | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 363 (206 edge mismatches, 157 high time errors) | `results/cd_demo_test_bug1.log` |
| `BUG=2`: write does not restart | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 9972 | `results/cd_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

One assertion only (`A_KNOWN`). The output is checked at the clock edges, so a glitch between edges is not seen. The behaviour of a write is the restart defined in the spec, a glitch free change of the ratio is not a goal. The assertion pass counts were not collected. Not run on the course server.
