# alu test plan

Rule IDs refer to [spec.md](spec.md).

| ID | Rule | Check | Stimulus | Checker | Coverage |
|---|---|---|---|---|---|
| U1 | L1, L2 | `out_valid` timing, nothing after reset | idle clocks, then single operations | `al_sb` pipeline model, SVA `A_LATENCY`, `A_NO_VALID_WITHOUT_INPUT` | none |
| U2 | L3, L4 | Every operation on corner operands | all 8 ops x a, b in {00, 01, 7F, 80, FF} | `al_sb` reference function | `cp_op`, `cx_op_zero` |
| U3 | L3, L4 | Shift amounts 0 to 7 | SHL and SHR with `b[2:0]` = 0..7 on 0xA5 and 0x81 | `al_sb` | `cx_op_carry` |
| U4 | L4 | Carry and overflow of ADD and SUB | corner operands and random | `al_sb` | `cx_op_carry`, `cx_op_ovf` |
| U5 | L4 | `zero` flag | results of 0 for every op | `al_sb`, SVA `A_ZERO_FLAG` | `cx_op_zero` |
| U6 | L5 | Back-to-back operations | continuous valid for 200 clocks | `al_sb` | none |
| U7 | L2 | Idle clocks between operations, garbage operands with `in_valid = 0` | gaps and invalid operands | `al_sb`, SVA `A_NO_VALID_WITHOUT_INPUT` | none |
| U8 | L2 to L4 | Random operands, random valid density | random | all | all |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/alu_bug_carry.sv` | ADD carry is `a[7] & b[7]` instead of the carry out | U4 |
| `dut/bugs/alu_bug_ovf.sv` | SUB overflow uses the ADD formula | U4 |
