# clk_div test plan

The rules C1 to C5 are in [spec.md](spec.md). One test, `cd_demo_test`, runs a directed part and then random writes. The monitor samples at every rising and falling edge of `clk`.

## Checks

| Check | Where | Rules |
|---|---|---|
| `clk_out` equals the model at every clock edge (the model has the ratio register, a counter and the two flops of the odd ratio) | scoreboard, `EDGE` lines | C1 to C3 |
| Rising edge to rising edge is exactly 2 * D clock edges, from the second rising edge after a restart. A measurement independent of the model | scoreboard, `PERIOD` | C4 |
| High time is exactly D clock edges (half clocks) | scoreboard, `HIGH TIME` | C4 |
| `clk_out` is never X after the first reset | SVA `A_KNOWN` | C1 |

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| U1 | Reset value, ratio 2 | C1 |
| U2 | Ratios 0 to 20, each runs at least 4 periods | C2, C4 |
| U3 | Large ratios 33, 64, 127, 128, 200, 255 | C4 |
| U4 | Writes in the middle of a phase, odd to even, even to odd, back to back writes | C3, C5 |
| U5 | Reset in the middle of a run | C1 |
| U6 | Random writes: ratio, wait, random reset | all |

## Coverage

| Group | Content |
|---|---|
| `cg_div` | ratio written: 0 or 1, 2, 3, 4, odd 5 to 15, even 6 to 16, above 100, 255, other |
| `cg_wr` | parity change (even to odd, odd to even, same) crossed with `clk_out` high or low at the write |
| `cg_rst` | a reset while the counter runs |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `clk_div_bug_duty.sv` | an odd ratio uses `pos` alone, without the half clock delayed copy | `EDGE` check and `HIGH TIME`, U2 |
| 2 | `clk_div_bug_restart.sv` | a write does not restart the counter | `EDGE` check, U4 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.
