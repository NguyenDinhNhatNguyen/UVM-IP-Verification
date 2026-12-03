# async_fifo test plan

Rule IDs refer to [spec.md](spec.md). The test is run with 4 clock configurations (period of `wr_clk`, period of `rd_clk`, offset of `rd_clk`, in ns):

| Configuration | wr_clk | rd_clk | offset | Purpose |
|---|---|---|---|---|
| fast write, slow read | 10 | 25 | 0 | the FIFO fills up |
| slow write, fast read | 25 | 10 | 0 | the FIFO is mostly empty |
| equal frequency | 10 | 10 | 3 | same frequency, different phase |
| odd ratio | 13 | 17 | 0 | no simple ratio between the clocks |

| ID | Rule | Check | Stimulus | Checker | Coverage |
|---|---|---|---|---|---|
| A1 | Q1 | State during and after reset | reset of both domains at the start | `af_sb`, SVA `A_EMPTY_KNOWN`, `A_FULL_KNOWN` | none |
| A2 | Q2, Q3, Q4 | Order and integrity of the data | phases of write-heavy, read-heavy and balanced traffic | `af_sb` queue model | `cp_occ` |
| A3 | Q5 | No overflow, no underflow | writes while `full`, reads while `empty` | `af_sb` flag check at every sample | `cp_event` dropped write, ignored read |
| A4 | Q6 | Flags do not stay wrong | traffic with idle phases so that the flags must fall | `af_sb` stuck counters | `cp_occ` |
| A5 | Q7 | Gray pointers change by one bit | all traffic | assertions inside `dut/async_fifo.sv` | none |
| A6 | Q8 | The whole depth is usable | write-only phase until `full` | `af_sb` (occupancy must reach `DEPTH` before `full`) | `cp_occ` full |
| A7 | Q2, Q3 | Writes and reads at 100% probability, and idle phases | all phases | `af_sb` | `cp_event` |
| A8 | all | Four clock configurations | the table above | all | `cg_ratio` |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/async_fifo_bug_full.sv` | the `full` compare does not invert the 2 MSBs of the synchronized read pointer | A4, A6 |
| `dut/bugs/async_fifo_bug_empty.sv` | `empty` is compared using the current read pointer instead of the next one | A3 |

Limit: a zero-delay RTL simulation does not show metastability or glitches on the pointer buses, so this testbench does not prove clock domain crossing safety. It checks the function of the FIFO and the conservative behavior of the flags.
