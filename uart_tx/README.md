# uart_tx: UART transmitter testbench

UVM testbench for a simple UART transmitter (`dut/transmitter.v`): the byte on `i_Tx_Byte` is sent on `o_Tx_Serial` when `i_Tx_DV` pulses, as 1 start bit, 8 data bits LSB first, 1 stop bit.

## DUT facts used by the testbench

| Item | Value | Source |
|---|---|---|
| Module | `transmitter` | `dut/transmitter.v` |
| Ports | `i_Clock`, `i_Tx_DV`, `i_Tx_Byte[7:0]`, `o_Tx_Active`, `o_Tx_Serial`, `o_Tx_Done` | `dut/transmitter.v` |
| `CLKS_PER_BIT` | default 2 in the RTL, set to 87 in `tb/env/top.sv` | `dut/transmitter.v` |
| Reset | none | `dut/transmitter.v` |
| `i_Tx_DV` | sampled only in the idle state, so a pulse during a frame is ignored | `dut/transmitter.v` |
| `o_Tx_Active` | high for 10 bit times | observed, checked by `A_ACTIVE_LEN` |
| `o_Tx_Done` | 2 clock pulse after the frame | observed, checked by `A_DONE_PULSE` |
| Start bit | 2 clocks after the `i_Tx_DV` pulse | observed, checked by `A_START_LATENCY` |

The timing facts marked "observed" are derived from the RTL source and confirmed by simulation. The RTL has no written specification, so they describe this DUT and not a standard.

## Architecture

```
utx_demo_seq -> utx_driver -> i_Tx_DV, i_Tx_Byte -> transmitter -> o_Tx_Serial -> utx_monitor (decodes the line)
        (ref_ap) -> utx_sb (ref fifo + actual fifo) <- (act_ap)
        (cov_ap) -> utx_cov (tx_data and cg_busy covergroups)
utx_if: SVA A_IDLE_HIGH, A_LOW_WIDTH, A_HIGH_WIDTH, A_START_LATENCY, A_ACTIVE_LEN, A_DONE_PULSE, A_NO_DONE_WHILE_ACTIVE
```

The monitor works like a UART receiver: it finds the start bit, samples each bit in the middle of its bit time, and checks start bit 0 and stop bit 1.

## Tests

| Test | Stimulus | Expected result |
|---|---|---|
| `utx_demo_test` | 6 corner bytes (00, FF, 55, AA, 01, 80), then 20 random bytes with random idle gaps (0 to 200 clocks) | 26 matched, `tx_data` coverage 100% |
| `utx_busy_test` | Same, plus an extra `i_Tx_DV` pulse with another byte in the middle of every 3rd random frame | 26 matched, no extra frame, `cg_busy` 100% |

Plusarg `+NUM_WRITE=<n>` sets the number of random bytes (default 20).

## Run

```
cd sim
./run_questa.sh utx_demo_test
./run_questa.sh utx_busy_test
BUG=1 ./run_questa.sh utx_demo_test     # data bit order reversed
BUG=2 ./run_questa.sh utx_demo_test     # data bit one clock too short
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `utx_demo_test` | frames 26, matched 26, `UVM_ERROR` 0, no assertion failure | `results/utx_demo_test.log` |
| `utx_busy_test` | frames 26, matched 26, `UVM_ERROR` 0, no assertion failure, `cg_busy` 100% | `results/utx_busy_test.log` |
| `utx_demo_test` with `BUG=1` | 24 mismatches, `UVM_ERROR` 24 | `results/utx_demo_test_bug.log` |
| `utx_demo_test` with `BUG=2` | `A_ACTIVE_LEN`, `A_HIGH_WIDTH`, `A_LOW_WIDTH` fail, data still decodes correctly | `results/utx_demo_test_bug_timing.log` |

Test plan: [docs/test-plan.md](docs/test-plan.md).

## Limits

No reset test (the DUT has no reset). Only `CLKS_PER_BIT = 87` is tested. The assertion pass counts were not collected, so non-vacuous assertions are shown by the `BUG=2` run.
