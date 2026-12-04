# debouncer: input debouncer testbench

UVM testbench for a debouncer with a filter time of 8 clocks, a two flop input synchronizer and one clock pulses for the rising and the falling edge of the filtered signal, written for this repository (`dut/debouncer.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard.

## Architecture

```
db_demo_seq -> db_driver (reset, or one level of din per item) -> debouncer
db_monitor samples every clock -> db_sb (reference model: din delayed by 2, run counter, coverage)
db_if: SVA A_KNOWN, A_RISE, A_FALL
```
The scoreboard keeps its own delayed copy of `din` and a run counter of the clocks where the delayed value differs from `dout`. It compares `dout`, `rise` and `fall` at every clock.

## Test

`db_demo_test`: a clean press and release, high and low pulses of 1 to 12 clocks, bounces, reset while counting, then random segments of constant `din`. Plusarg `+NUM_RAND=<n>` sets the random segments (default 300).

## Run

```
cd sim
./run_questa.sh db_demo_test
BUG=1 ./run_questa.sh db_demo_test      # the output changes after 7 clocks instead of 8
BUG=2 ./run_questa.sh db_demo_test      # no falling edge pulse
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `db_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): clocks checked 4460, matched 4460, mismatched 0, 42 filtered pulses | `results/db_demo_test.log` |
| `BUG=1`: threshold one clock short | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 330 | `results/db_demo_test_bug1.log` |
| `BUG=2`: no falling edge pulse | caught in 5 of 5 seeds, also by `A_FALL`. Stored log: `UVM_ERROR` 72, assertion failures 72 | `results/db_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

Only the filter time of 8 clocks is tested (the parameter `N` is not varied). `din` changes only after a clock edge, so a change at the edge itself (metastability) is not modelled. The edge assertions skip the two clocks after a reset sample, the scoreboard still checks them. The assertion pass counts were not collected. Not run on the course server.
