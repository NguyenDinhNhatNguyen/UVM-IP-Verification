# cdc_handshake: clock domain crossing handshake testbench

UVM testbench for a 32 bit word transfer between two asynchronous clock domains with a toggle request and a toggle acknowledge, each through a two flop synchronizer, written for this repository (`dut/cdc_handshake.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard.

## Architecture

```
ch_demo_seq -> ch_driver (source: waits a gap, offers the word until accepted, then drives garbage on src_data; changes the clock periods) -> cdc_handshake
ch_monitor (accept at the source clock, delivery at the destination clock, counts destination edges) -> ch_sb (queue of accepted words, order, data, latency, coverage)
ch_if: generates the two clocks and the resets; SVA A_READY_DROPS, A_SRC_HOLD, A_DST_PULSE, A_READY_KNOWN, A_VALID_KNOWN
```
The two clocks come from the interface. Their periods are changed during the run, so the destination clock is much faster, faster, equal, slower and much slower than the source clock in the same run. The destination clock starts 0.37 ns late and all periods are multiples of 1 ns, so two clock edges never coincide. The scoreboard checks that every word is delivered once, in order, with the right data, and that the delivery is seen at the 4th destination edge after the accept.

## Test

`ch_demo_test`: corner data, five clock ratios with gaps of 0, 1, 5 and 80 source clocks, words that wait for `src_ready`, then random ratios, gaps and data. Plusarg `+NUM_RAND=<n>` sets the random words (default 120).

## Run

```
cd sim
./run_questa.sh ch_demo_test
BUG=1 ./run_questa.sh ch_demo_test      # one synchronizer flop is bypassed (delivery one destination edge early)
BUG=2 ./run_questa.sh ch_demo_test      # the data register follows src_data, it is not held
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `ch_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): 192 words accepted and delivered, all matched, latency errors 0 | `results/ch_demo_test.log` |
| `BUG=1`: flop bypassed | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 222 (latency 3 edges instead of 4 for all 192 words, and an accept before the previous word reached the destination) | `results/ch_demo_test_bug1.log` |
| `BUG=2`: data not held | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 147 (wrong data) | `results/ch_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

This is an RTL simulation. It has no metastability and no clock jitter, so it does not prove that the synchronizers work in silicon. Only the protocol, the order, the data and the latency in destination edges are checked. The exact latency check (4 edges) is valid only because no edges coincide. Both resets are asserted and released together. The reset is applied only at the start of the run. A CDC tool (structural check of the synchronizers) was not run. The assertion pass counts were not collected. Not run on the course server.
