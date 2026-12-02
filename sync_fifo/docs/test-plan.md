# sync_fifo test plan

Rule IDs refer to [spec.md](spec.md).

| ID | Rule | Check | Stimulus | Checker | Coverage |
|---|---|---|---|---|---|
| F1 | R1 | State after reset | reset at start | `sf_sb` flag check, SVA | none |
| F2 | R2, R4 | Written data is read back in order | fill, drain, random traffic | `sf_sb` queue model | `cp_data` |
| F3 | R2 | FIFO becomes full after `DEPTH` writes | fill | `sf_sb` flag check, SVA `A_FULL_EQ` | `cp_state` full |
| F4 | R5 | Write when full is dropped | extra writes at full, write with read at full | `sf_sb`, SVA `A_FULL_DROP` | `cp_op x cp_state` (write at full) |
| F5 | R3 | FIFO becomes empty after `DEPTH` reads | drain | `sf_sb` flag check, SVA `A_EMPTY_EQ` | `cp_state` empty |
| F6 | R6 | Read when empty is ignored | extra reads at empty, write with read at empty | `sf_sb`, SVA `A_EMPTY_HOLD` | `cp_op x cp_state` (read at empty) |
| F7 | R7 | Simultaneous write and read keep `count` | half full, many cycles with both | `sf_sb`, SVA `A_BOTH_SAME` | `cp_op` both, `cp_state` mid |
| F8 | R8 | `count <= DEPTH`, never full and empty | all | SVA `A_COUNT_RANGE`, `A_NOT_FULL_AND_EMPTY` | none |
| F9 | R9 | `overflow` and `underflow` pulses | extra writes at full, extra reads at empty | `sf_sb` pulse check | `cp_overflow`, `cp_underflow` |
| F10 | R2 to R7 | Random traffic with write-heavy, read-heavy and balanced phases | random phases | all | `cp_op x cp_state` cross |
| F11 | R4 | Pointer wrap-around | more than `2 x DEPTH` words through the FIFO | `sf_sb` | none |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/sync_fifo_bug_overflow.sv` | write is accepted when full, so old data is overwritten | F2, F4, F9 |
| `dut/bugs/sync_fifo_bug_full.sv` | `full` is set one entry early | F3, F8 |
