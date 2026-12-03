# sync_ram test plan

Rule IDs refer to [spec.md](spec.md).

| ID | Rule | Check | Stimulus | Checker | Coverage |
|---|---|---|---|---|---|
| M1 | S1, S3 | Written data is read back | write all 32 addresses, then read all | `rm_sb` memory model | `cp_wr_addr`, `cp_rd_addr` |
| M2 | S2 | `rd_valid` timing | single reads, gaps, back-to-back reads | `rm_sb`, SVA `A_RVALID` | `cp_op` |
| M3 | S4 | Read and write of the same address in the same clock returns the old data | for each address: write new data and read the same address together, then read again | `rm_sb` | `cp_same_addr` |
| M4 | S5 | No aliasing between addresses | data pattern that depends on the address, over-write of single addresses, full read back | `rm_sb` | `cp_wr_addr` |
| M5 | S1 to S4 | Data corners | 00 and FF at the first and last address | `rm_sb` | `cp_data` |
| M6 | S1 to S4 | Random traffic: writes, reads and both in the same clock | random | all | `cp_op x` address bins |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/sync_ram_bug_alias.sv` | write address bit 4 is ignored (addresses 16 to 31 alias 0 to 15) | M1, M4 |
| `dut/bugs/sync_ram_bug_rdw.sv` | a read of the address written in the same clock returns the new data | M3 |
