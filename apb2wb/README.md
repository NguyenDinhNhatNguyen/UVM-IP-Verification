# apb2wb: APB to Wishbone bridge testbench

UVM testbench for a combinational bridge from APB (with `PREADY`, `PSLVERR` and `PSTRB`) to a Wishbone classic master port, with wait states and a timeout of 16 clocks, written for this repository (`dut/apb2wb.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard. The Wishbone slave is a testbench model, not a third party core.

## Architecture

```
br_demo_seq -> br_driver (APB master + Wishbone slave model: 16 word memory, planned ack delay, err) -> apb2wb
br_driver --plan--> br_sb ; br_monitor samples every clock -> br_sb (request and payload per clock, PREADY/PSLVERR rule, per access check, memory model, coverage)
br_if: SVA A_WB_REQ, A_WB_PAYLOAD, A_PREADY_ONLY_ACCESS, A_PSLVERR_WITH_READY
```
The slave model answers after a planned delay of 1 to 15 clocks, never (delay 16 or more, to force the timeout), or with `err`. Addresses from 0x40 answer with `err`. The scoreboard receives the plan of every access and checks the access clock where `PREADY` rises, the error flag and, for a read, the data against a memory model that only successful writes update.

## Test

`br_demo_test`: write and read of every word, every delay from 1 to 15, timeouts of reads and writes, slave errors and unmapped addresses, strobes, a timeout followed at once by normal accesses, then random accesses. Plusarg `+NUM_RAND=<n>` sets the random accesses (default 400).

## Run

```
cd sim
./run_questa.sh br_demo_test
BUG=1 ./run_questa.sh br_demo_test      # read data taken at the first access clock
BUG=2 ./run_questa.sh br_demo_test      # PSLVERR not set on a timeout
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `br_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): accesses 471, all matched, reads 199, timeouts 20, slave errors 29, unmapped 24 | `results/br_demo_test.log` |
| `BUG=1`: read data at the first clock | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 199 (read data mismatches) | `results/br_demo_test_bug1.log` |
| `BUG=2`: no `PSLVERR` on timeout | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 40 (access and pin errors on the 20 timeouts) | `results/br_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

The reset is applied only at the start of the run. Only Wishbone classic single cycles exist, no burst, no registered feedback cycles. The APB master never starts a new transfer before the previous one ends. `PRDATA` outside a read answered by `wb_ack` is not specified and not tested. The assertion pass counts were not collected. Not run on the course server.
