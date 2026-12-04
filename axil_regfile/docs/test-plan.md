# axil_regfile test plan

The rules A1 to A7 are in [spec.md](spec.md). One test, `ax_demo_test`, runs a directed part and then random operations. The testbench is the AXI4-Lite master. Every channel has its own delay.

## Checks

| Check | Where | Rules |
|---|---|---|
| A write is formed by an AW and a W handshake, in any order. `bvalid` comes only after both, within 4 clocks, with `bresp` OKAY for `REG0` to `REG2` and SLVERR for `ID` and unmapped addresses | scoreboard, `WRITE` lines | A2, A3 |
| The register model is updated at the B handshake with the strobes. `rdata` and `rresp` of every read equal the model, within 3 clocks of the AR handshake | scoreboard, `READ` lines | A3, A4, A5 |
| `bvalid` or `rvalid` without a request | scoreboard | A2, A5 |
| `bresp`, `rdata`, `rresp` stable while valid and not ready, valid not dropped | SVA `A_S_B`, `A_S_R` | A5 |
| No X on ready, valid and responses | SVA `A_S_KNOWN`, `A_S_RESP_KNOWN` | A1 |
| The master keeps valid and payload stable until ready | SVA `A_M_AW`, `A_M_W`, `A_M_AR` | A7 |

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| A1 | Reset values of the four registers | A1 |
| A2 | Write and read back `REG0` to `REG2` with all strobes | A3, A4 |
| A3 | Strobes: each lane alone, two lanes, `wstrb` = 0 | A3 |
| A4 | Write to `ID`, to 0x10, 0x80, 0xFC: SLVERR, no change. Read of the same addresses | A3, A4 |
| A5 | AW before W, W before AW, same clock, delayed by several clocks | A2 |
| A6 | Late and early `bready` and `rready` | A5, A6 |
| A7 | A read in parallel with a write (other register, also wrong addresses) | A2, A4 |
| A8 | Random writes, reads, parallel operations, idle | all |

## Coverage

| Group | Content |
|---|---|
| `cg_wr` | address class (`REG0`, `REG1`, `REG2`, `ID`, unmapped) crossed with strobe class (none, all, one lane, two or three lanes) |
| `cg_order` | AW first, W first, same clock, crossed with `bready` early or late |
| `cg_rd` | address class crossed with `rready` early or late |
| `cg_par` | a read starts while a write is in flight, or alone |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `axil_regfile_bug_strb.sv` | the strobes are ignored | `READ` check after A3 |
| 2 | `axil_regfile_bug_resp.sv` | a write to `ID` or an unmapped address answers OKAY | `WRITE` check after A4 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.
