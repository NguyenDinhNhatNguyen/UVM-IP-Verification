# ahb2apb: AHB-Lite to APB bridge testbench

UVM testbench for an AHB-Lite slave to APB master bridge, written for this repository (`dut/ahb2apb.sv`): 32 bit single transfers, every beat of a burst is a separate APB transfer, APB wait states become AHB wait states, `PSLVERR` becomes the two cycle ERROR response. The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard. This is a third bus after APB and Wishbone, and it is the simplest AHB-Lite subset (see Limits).

## Architecture

```
ha_demo_seq -> ha_driver: AHB-Lite master (pipelined address and data phases, cancel after the first ERROR clock) + APB slave (16 word memory, planned wait states, errors) -> ahb2apb
ha_monitor samples every clock -> ha_sb (cycle accurate model of the bridge, memory model for the end to end data check, coverage)
ha_if: SVA A_WAIT_AFTER_ACCEPT, A_SETUP_ACCESS, A_PENABLE_PSEL, A_ACCESS_STABLE, A_ERR_FIRST, A_ERR_SECOND, A_KNOWN
```
The scoreboard advances a model of the bridge one step per clock and compares `HREADYOUT`, `HRESP`, `PSEL`, `PENABLE`, `PADDR`, `PWRITE`, `PWDATA` (writes) and `HRDATA` (the clock after an OK read) at every clock. A second model of the slave memory checks that an OK read returns the word last written.

## Test

`ha_demo_test`: write and read of every word, every APB wait state count from 0 to 10, back to back transfers (NONSEQ and SEQ), IDLE, BUSY and not selected address phases, ERROR responses on reads and writes with and without wait states and on the addresses from 0x40, then random transfers. Plusarg `+NUM_RAND=<n>` sets the random items (default 300).

## Run

```
cd sim
./run_questa.sh ha_demo_test
BUG=1 ./run_questa.sh ha_demo_test      # write data taken in the address phase
BUG=2 ./run_questa.sh ha_demo_test      # the ERROR response lasts one clock
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `ha_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): clocks 1751, transfers 305 (144 writes, 161 reads), errors 44, back to back 171, reads matched 147, pin errors 0 | `results/ha_demo_test.log` |
| `BUG=1`: write data in the address phase | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 692 (`PWDATA` mismatches and the end to end read check) | `results/ha_demo_test_bug1.log` |
| `BUG=2`: one clock ERROR response | caught in 5 of 5 seeds, by `UVM_ERROR` (430 in the stored log) and by assertion failures (`A_ERR_SECOND`, 30 to 40 per seed) | `results/ha_demo_test_bug2.log` |

All three logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between. The summary line is in the kept end.

## Limits

Only 32 bit single transfers: `HSIZE`, `HBURST`, `HPROT` and `HMASTLOCK` are not built, an AHB burst is handled as separate transfers, and there is no byte strobe on the APB side. The bus has one slave, `HREADY` is the `HREADYOUT` of the bridge, so a wait state caused by another slave is not tested. The master cancels the address phase after the first ERROR clock, as the AHB-Lite rule says, and the bridge ignores an address phase in the second ERROR clock without a test that provokes it. The reset is applied only at the start of the run. The bridge has no timeout for `PREADY`. The assertion pass counts were not collected. Not run on the course server.
