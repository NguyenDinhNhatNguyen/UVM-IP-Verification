# uart_rx: UART receiver testbench

UVM testbench for a simple UART receiver (`dut/receiver.v`): 1 start bit, 8 data bits LSB first, 1 stop bit, no parity, `o_Rx_DV` high for one clock when a byte is ready.

## DUT

| Item | Value | Source |
|---|---|---|
| Module | `receiver` | `dut/receiver.v` |
| Inputs and outputs | `i_Clock`, `i_Rx_Serial`, `o_Rx_DV`, `o_Rx_Byte[7:0]` | `dut/receiver.v` |
| `CLKS_PER_BIT` | 87 | `dut/receiver.v` |
| Reset | none, registers start from initial values | `dut/receiver.v` |
| Input sync | 2 flip-flops before the state machine | `dut/receiver.v` |

The testbench drives 88 clocks per bit. The DUT samples near the middle of each bit, so the 1 clock per bit drift is tolerated. The clock in `clk_rst_if` toggles every 5 ns, so the simulation clock is 100 MHz.

## Architecture

```
uart_demo_seq -> uart_driver -> rx_data -> receiver -> o_valid, o_data -> uart_slave_monitor
      (ref_ap) -> uart_sb (ref fifo + actual fifo) <- (act_ap)
      (cov_ap) -> uart_cov (rx_data and cg_err covergroups)
uart_if: SVA A_DATA_STABLE_VALID, A_DATA_HOLD, A_VALID_PULSE, A_DATA_KNOWN, C_VALID, C_HOLD
```

| Component | File |
|---|---|
| Transaction | `tb/tlm/uart_tlm.sv` |
| Sequence | `tb/agt/master/seq/uart_demo_seq.sv` |
| Driver and agent | `tb/agt/master/` |
| Monitor and agent | `tb/agt/slave/` |
| Scoreboard | `tb/chk/sb.sv` |
| Coverage | `tb/cov/uart_cov.sv` |
| Environment and top | `tb/env/` |
| Tests | `tb/tst/` |

## Tests

| Test | Stimulus | Expected result |
|---|---|---|
| `uart_demo_test` | 6 corner bytes (00, FF, 55, AA, 01, 80), then 20 random bytes with random idle gaps | 26 matched, `rx_data` coverage 100% |
| `uart_err_test` | Same frames, plus false start glitches and 5 frames with flipped data bits | 5 `Expected MISMATCH` warnings, no `UVM_ERROR`, `cg_err` 100% |

Plusarg `+NUM_WRITE=<n>` sets the number of random bytes (default 20).

## Run

```
cd sim
./run_questa.sh uart_demo_test
./run_questa.sh uart_err_test
BUG=1 ./run_questa.sh uart_demo_test     # reversed bit order in the DUT
```

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `uart_demo_test` | matched=26, `UVM_ERROR` 0, `rx_data` 100% | `results/uart_demo_test.log` |
| `uart_err_test` | matched=21, mismatched=5 (all injected), `UVM_ERROR` 0, `cg_err` 100% | `results/uart_err_test.log` |
| `uart_demo_test` with bug | `UVM_ERROR` 23 | `results/uart_demo_test_bug.log` |

Test plan: [docs/test-plan.md](docs/test-plan.md).

## Limits

No reset test (the DUT has no reset). Baud tolerance beyond the 88 versus 87 clocks per bit is not tested.
