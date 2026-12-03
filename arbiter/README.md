# arbiter: round-robin arbiter testbench

UVM testbench for a round-robin arbiter for 4 requesters with a registered one-hot grant, written for this repository (`dut/arbiter.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench.

## Architecture

```
ar_demo_seq -> ar_driver (reset, req for one clock per item) -> arbiter
ar_monitor samples every clock -> ar_sb (round-robin model, expected grant of the next clock,
                                         wait counters for starvation, coverage cg_arb)
arb_if: SVA A_GRANT_ONEHOT0, A_GRANT_NEEDS_REQ, A_NO_REQ_NO_GRANT
```
The grant seen at a clock was decided from `req` at the clock before, so the scoreboard computes the expected grant at the end of every step. The wait counters check independently that a requester that holds `req` high is granted within 4 clocks.

## Test

`ar_demo_test`: all four requesters for 20 clocks right after reset, single requesters, every non-zero request pattern held for 8 clocks, requests that drop after one clock, requester 0 and 3 holding `req` while the others change, then random request patterns in three densities. Plusarg `+NUM_RAND=<n>` sets the random clocks (default 300).

## Run

```
cd sim
./run_questa.sh ar_demo_test
BUG=1 ./run_questa.sh ar_demo_test      # fixed priority
BUG=2 ./run_questa.sh ar_demo_test      # grant without a request
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `ar_demo_test`, 20 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log: grants 467, matched 467, mismatched 0, starvation errors 0, cg arb 100.0% | `results/ar_demo_test.log` |
| `BUG=1`: fixed priority instead of round-robin | bug caught: `UVM_ERROR` 263, mismatched 208, starvation errors 55 | `results/ar_demo_test_bug1.log` |
| `BUG=2`: grant of requester 0 when nobody requests | bug caught: `UVM_ERROR` 462, mismatched 462, SVA `A_GRANT_NEEDS_REQ` 300, `A_GRANT_ONEHOT0` 342, `A_NO_REQ_NO_GRANT` 119 | `results/ar_demo_test_bug2.log` |

## Limits

Only 4 requesters. No reset in the middle of traffic. The assertion pass counts were not collected.
