# async_fifo: asynchronous FIFO testbench

UVM testbench for an asynchronous FIFO with independent write and read clocks, Gray coded pointers and 2 flip-flop synchronizers, written for this repository (`dut/async_fifo.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench.

## Architecture

```
af_phase_seq (write phases) -> af_wr_driver (resets both domains, wr_en with random data) -> async_fifo
af_phase_seq (read phases)  -> af_rd_driver (rd_en)                                        -> async_fifo
af_monitor: one event per wr_clk edge and one per rd_clk edge -> af_sb (queue model, flag checks, coverage)
afifo_if: generates the two clocks and the two resets, SVA A_FULL_KNOWN, A_EMPTY_KNOWN, A_EMPTY_IN_RESET
dut/async_fifo.sv: assertions a_wgray_one_bit and a_rgray_one_bit (Gray pointers change by at most one bit)
```

The scoreboard receives the events of both domains in time order and keeps a queue of the words. Every accepted read must return the oldest accepted write. The flags must be conservative: `full` is 1 when the FIFO holds `DEPTH` words and `empty` is 1 when it holds none. A flag that stays wrong for more than 6 clocks of its own domain is an error (the specification allows 4).

## Test

`af_demo_test`: phases of write and read traffic in the two domains (full speed, 30%, idle, bursts), with the enable asserted also while the FIFO is full or empty, then a final drain. The clocks are set with plusargs `+WR_PERIOD=<ns> +RD_PERIOD=<ns> +RD_OFFSET=<ns>` (default 10, 10, 0).

## Run

```
cd sim
./run_questa.sh af_demo_test +WR_PERIOD=10 +RD_PERIOD=25
./run_questa.sh af_demo_test +WR_PERIOD=13 +RD_PERIOD=17
BUG=1 ./run_questa.sh af_demo_test +WR_PERIOD=10 +RD_PERIOD=25     # full compare without MSB inversion
BUG=2 ./run_questa.sh af_demo_test +WR_PERIOD=10 +RD_PERIOD=25     # empty compared with the current read pointer
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `fast_wr`: fast write, slow read (wr 10 ns, rd 25 ns, offset 0 ns), 6 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, `cg_af` 100%. The stored log: writes 94, reads 94, matched 94, dropped writes 160, ignored reads 299, overflows 0, underflows 0, flag errors 0, max words 16 | `results/af_demo_test_fast_wr.log` |
| `slow_wr`: slow write, fast read (wr 25 ns, rd 10 ns, offset 0 ns), 6 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, `cg_af` 100%. The stored log: writes 96, reads 96, matched 96, dropped writes 152, ignored reads 291, overflows 0, underflows 0, flag errors 0, max words 16 | `results/af_demo_test_slow_wr.log` |
| `equal`: equal frequency, different phase (wr 10 ns, rd 10 ns, offset 3 ns), 6 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, `cg_af` 100%. The stored log: writes 203, reads 203, matched 203, dropped writes 40, ignored reads 197, overflows 0, underflows 0, flag errors 0, max words 16 | `results/af_demo_test_equal.log` |
| `odd`: odd ratio (wr 13 ns, rd 17 ns, offset 0 ns), 6 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, `cg_af` 100%. The stored log: writes 161, reads 161, matched 161, dropped writes 84, ignored reads 233, overflows 0, underflows 0, flag errors 0, max words 16 | `results/af_demo_test_odd.log` |
| `BUG=1`: the `full` compare does not invert the 2 MSBs (clocks 10 and 25 ns) | bug caught: `UVM_ERROR` 207, flag errors 207. `full` stays high after reset, so 0 words are ever accepted | `results/af_demo_test_bug1.log` |
| `BUG=2`: `empty` uses the current read pointer (clocks 10 and 25 ns) | bug caught: `UVM_ERROR` 147, underflows 64, flag errors 83 | `results/af_demo_test_bug2.log` |

## Limits

A zero-delay RTL simulation does not show metastability or glitches on the pointer buses, so this testbench does not prove clock domain crossing safety. It checks the function of the FIFO and the conservative behavior of the flags. Only `DEPTH = 16` and `DATA_W = 8` are tested, and one reset at the start. The assertion pass counts were not collected.
