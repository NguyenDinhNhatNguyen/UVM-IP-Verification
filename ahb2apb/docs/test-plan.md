# ahb2apb test plan

The rules H1 to H7 are in [spec.md](spec.md). One test, `ha_demo_test`, runs a directed part and then random transfers. The testbench is the AHB-Lite master (pipelined address and data phases, cancel after the first ERROR clock) and the APB slave (a 16 word memory at 0x00 to 0x3F, a planned number of wait states per transfer, errors on request and on addresses from 0x40). The scoreboard advances a model of the bridge one step per clock and compares every output at every clock. A second model of the memory checks the data end to end.

## Checks

| Check | Where | Rules |
|---|---|---|
| `HREADYOUT`, `HRESP`, `PSEL`, `PENABLE`, `PADDR`, `PWRITE` equal the model at every clock, `PWDATA` for writes, `HRDATA` in the clock of H5 | scoreboard, `CLOCK` lines | H1 to H7 |
| Data of an OK read equals the last OK write of the same word (reset value 0) | scoreboard, memory model, `READ` lines | H5 |
| Access phase follows the setup phase, stable payload in the access phase | SVA `A_SETUP_ACCESS`, `A_ACCESS_STABLE`, `A_PENABLE_PSEL` | H3, H4 |
| ERROR response is two clocks, never alone | SVA `A_ERR_FIRST`, `A_ERR_SECOND` | H6 |
| `HREADYOUT` is 0 in the clock after an accepted address phase | SVA `A_WAIT_AFTER_ACCEPT` | H3 |
| No X on the outputs after reset | SVA `A_KNOWN` | H1 |

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| H1 | Reset values, idle bus, idle clocks | H1, H2 |
| H2 | Write and read of every word, single transfers | H3 to H5 |
| H3 | Every APB wait state count from 0 to 7, read and write | H4, H5 |
| H4 | Back to back transfers (NONSEQ then SEQ, read after write, write after read, same and different addresses) | H5 |
| H5 | `HTRANS` = IDLE, BUSY and `HSEL` = 0 with NONSEQ in between | H2 |
| H6 | ERROR responses: APB slave error on a read and on a write (with 0 and with several wait states), unmapped addresses (0x40 and above), followed at once by normal transfers, the transfer after the error is cancelled | H6 |
| H7 | Random transfers, wait states, errors, idle gaps | all |

## Coverage

| Group | Content |
|---|---|
| `cg_xfer` | operation (read, write) crossed with the number of APB access clocks (1, 2, 3 or 4, 5 or more) |
| `cg_err` | result (OKAY, ERROR) crossed with the operation |
| `cg_ahb` | kind of address phase seen while the bridge is idle (IDLE, BUSY, NONSEQ selected, SEQ selected, NONSEQ not selected), and an accepted transfer back to back or after a gap |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `ahb2apb_bug_wdata.sv` | the write data is taken in the address phase (it is the data of the previous transfer) | `CLOCK` check of `PWDATA` after H2 |
| 2 | `ahb2apb_bug_resp.sv` | the ERROR response lasts one clock (`HREADYOUT` = 1 with the first `HRESP` = 1) | `CLOCK` check and SVA after H6 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.
