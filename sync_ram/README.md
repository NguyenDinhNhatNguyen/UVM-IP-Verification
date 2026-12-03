# sync_ram: simple dual-port RAM testbench

UVM testbench for a 32 x 8 simple dual-port synchronous RAM with read-first behavior, written for this repository (`dut/sync_ram.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench.

## Architecture

```
rm_demo_seq -> rm_driver (write port and read port per clock) -> sync_ram
rm_monitor samples every clock -> rm_sb (memory model, read first, coverage cg_ram, cg_wr, cg_rd)
ram_if: SVA A_RVALID
```
The scoreboard keeps the content before the write of the same clock, so a read and a write of the same address in one clock must return the old data.

## Test

`rm_demo_test`: write all 32 addresses with data that depends on the address, read all back, write and read the same address in the same clock and then read again, over-writes of single addresses with neighbour reads, single reads with gaps, then random traffic. Plusarg `+NUM_RAND=<n>` sets the random clocks (default 400).

## Run

```
cd sim
./run_questa.sh rm_demo_test
BUG=1 ./run_questa.sh rm_demo_test      # write address bit 4 ignored
BUG=2 ./run_questa.sh rm_demo_test      # read during write returns the new data
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `rm_demo_test`, 20 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log: writes 268, reads 320, matched 320, mismatched 0, unchecked 0, cg ram 100.0%, cg wr 100.0%, cg rd 100.0% | `results/rm_demo_test.log` |
| `BUG=1`: write address bit 4 is ignored (addresses 16 to 31 alias 0 to 15) | bug caught: `UVM_ERROR` 240, mismatched 240 | `results/rm_demo_test_bug1.log` |
| `BUG=2`: a read of the address written in the same clock returns the new data | bug caught: `UVM_ERROR` 90, mismatched 90 | `results/rm_demo_test_bug2.log` |

## Limits

Reads of never written addresses are not checked (rule S6). There is no reset. Only 32 x 8 is tested. The assertion pass counts were not collected.
