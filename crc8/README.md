# crc8: CRC-8 generator testbench

UVM testbench for a byte-wise CRC-8 generator (polynomial 0x07, initial value 0, no reflection, no final XOR), written for this repository (`dut/crc8.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench.

## Architecture

```
cr_demo_seq -> cr_driver (reset, start / in_valid / byte per clock) -> crc8
cr_monitor samples every clock -> cr_sb (CRC model by polynomial division, standard vector check,
                                          coverage cg_crc, cg_len)
crc_if: SVA A_VALID_DELAY, A_HOLD, A_START_CLEAR
```
Two references are used. The model computes the CRC by polynomial division (the RTL uses a shift loop). The check value 0xF4 for the ASCII string "123456789" comes from the CRC catalogue and does not depend on any code of this repository.

## Test

`cr_demo_test`: the standard vector (back to back and with gaps), corner bytes, `start` alone and `start` together with a byte, messages of 1, 3 and 16 bytes, gaps of 0 to 4 clocks, then random messages of 1 to 16 bytes. Plusarg `+NUM_RAND=<n>` sets the random messages (default 60).

## Run

```
cd sim
./run_questa.sh cr_demo_test
BUG=1 ./run_questa.sh cr_demo_test      # polynomial 0x31
BUG=2 ./run_questa.sh cr_demo_test      # start with a byte does not clear the CRC
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `cr_demo_test`, 20 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log: bytes 586, matched 586, mismatched 0, standard vector ok 2, standard vector bad 0, cg crc 100.0%, cg len 100.0% | `results/cr_demo_test.log` |
| `BUG=1`: polynomial 0x31 instead of 0x07 | bug caught: `UVM_ERROR` 2314, mismatched 628, standard vector bad 2 | `results/cr_demo_test_bug1.log` |
| `BUG=2`: `start` together with a byte does not clear the CRC | bug caught: `UVM_ERROR` 1147, mismatched 310, standard vector bad 1 | `results/cr_demo_test_bug2.log` |

## Limits

Only CRC-8 with polynomial 0x07. No reset in the middle of a message. The assertion pass counts were not collected.
