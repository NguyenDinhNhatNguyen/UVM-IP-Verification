# axil_regfile: AXI4-Lite register file testbench

UVM testbench for an AXI4-Lite slave with three read/write registers, a read-only ID register, byte write strobes and SLVERR responses for writes to `ID` and for unmapped addresses, written for this repository (`dut/axil_regfile.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard. Only the subset of AXI4-Lite in the specification is built (one outstanding write and one outstanding read).

## Architecture

```
ax_demo_seq -> ax_driver (AW, W, B, AR, R channels in parallel, a delay per channel) -> axil_regfile
ax_monitor samples every clock -> ax_sb (pairs AW and W, register model, B and R checks, latency, coverage)
ax_if: master side SVA A_M_AW, A_M_W, A_M_AR; slave side SVA A_S_B, A_S_R, A_S_KNOWN, A_S_RESP_KNOWN
```
The scoreboard pairs the AW and W handshakes of a write, updates the register model at the B handshake with the strobes, and checks `bresp`, `rdata`, `rresp` and the latency (B within 4 clocks, R within 3 clocks). It also flags a response without a request.

## Test

`ax_demo_test`: reset values, write and read back, strobes (each lane, none, several), writes to `ID` and to unmapped addresses, AW before W, W before AW and both in the same clock, early and late `bready` and `rready`, reads in parallel with writes, a directed sweep of every address class with every strobe class, then random operations. Plusarg `+NUM_RAND=<n>` sets the random operations (default 400).

## Run

```
cd sim
./run_questa.sh ax_demo_test
BUG=1 ./run_questa.sh ax_demo_test      # write strobes ignored
BUG=2 ./run_questa.sh ax_demo_test      # OKAY for a write to a wrong address
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `ax_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): writes 284, reads 283, all responses and data matched, reads during a write 85 | `results/ax_demo_test.log` |
| `BUG=1`: strobes ignored | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 106 (read data mismatches) | `results/ax_demo_test_bug1.log` |
| `BUG=2`: OKAY on a wrong address | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 107 (bad write responses) | `results/ax_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

The reset is applied only at the start of the run. Only one write and one read can be outstanding. A read at the same time as a write to the same register is not specified and not tested. The master model is the testbench itself, no third party AXI VIP was used. The assertion pass counts were not collected. Not run on the course server.
