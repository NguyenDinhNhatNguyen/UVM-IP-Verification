# mux: serializing mux testbench

UVM testbench for a serializing mux. A request carries a 2 bit channel and a 32 bit word. Requests wait in a queue of 6. Each word leaves as 4 bytes, one byte per clock (most significant byte first), on the output line of its channel. The RTL (`dut/mux.sv`) was written for this repository from [docs/spec.md](docs/spec.md). The test plan in [docs/test-plan.md](docs/test-plan.md) was written before the testbench.

The module is called `dut` and has the same ports as the mux used in the university course testbench. The testbench also runs against that mux (see the results). The course RTL is not part of this repository.

## Architecture

```
mx_demo_seq -> mx_driver (drives on the falling edge, waits while q_full) -> dut
mx_monitor samples every clock -> mx_sb (queue model: q_full, bytes per beat, valid runs, coverage)
mux_if: SVA A_NO_REQ_WHEN_FULL, A_VALID_KNOWN, A_VALID_RUN, A_ONE_LINE
```

The scoreboard accepts a request into its queue when `in_req` is 1 and fewer than 6 words are outstanding. A word is outstanding until the end of its fourth beat. At every clock it checks `q_full` against that count, then checks each output beat against the head word. It prints `QUEUED`, then `ENTRY ... EXPECTED ... ACTUAL ... MATCHED`.

## Test

`mx_demo_test`: every corner word on every channel, a block that accepts every channel at a low and a mid queue level, a burst of 16 back-to-back requests (the driver waits while `q_full` is 1), then random requests with random gaps. Plusarg `+NUM_RAND=<n>` sets the random requests (default 60).

## Run

```
cd sim
./run_questa.sh mx_demo_test
BUG=1 ./run_questa.sh mx_demo_test      # least significant byte first
BUG=2 ./run_questa.sh mx_demo_test      # q_full at 5 outstanding words
DUT_FILE=<path to another mux.sv> ./run_questa.sh mx_demo_test    # another DUT with the same module name and ports
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `mx_demo_test`, 20 random seeds | all passed: every word matched, `q_full` matched the model, no protocol error, no assertion failure, coverage 100% | `results/mx_demo_test.log` (one seed) |
| `mx_demo_test` with the course mux, 10 random seeds | all passed with no error | not stored (the course RTL is not published) |
| `BUG=1` | 116 of 125 words mismatched (the other 9 read the same in either byte order, for example 00000000 and FFFFFFFF), `UVM_ERROR` 116 | `results/mx_demo_test_bug1.log` |
| `BUG=2` | 115 `q_full` errors, all 125 words still matched, `UVM_ERROR` 115 | `results/mx_demo_test_bug2.log` |

## Limits

The values on the output lines while `valid` is 0 are not specified and not checked. Only a queue of 6 is tested. A reset in the middle of traffic is not tested. The assertion pass counts were not collected.
