# divider test plan

The rules D1 to D6 are in [spec.md](spec.md). One test, `dv_demo_test`, runs a directed part and then random operations.

## Checks

| Check | Where | Rules |
|---|---|---|
| `busy` and `done` equal the model at every clock (the model counts 16 busy clocks after an accepted start) | scoreboard, `CLOCK` lines | D1 to D5 |
| While `done` is 1: `quotient`, `remainder` and `div0` equal the SystemVerilog `/` and `%` of the operands sampled with `start` | scoreboard, `RESULT` lines | D2, D3, D6 |
| `busy` and `done` are never X after the first reset | SVA `A_KNOWN` | D1 |
| `busy` and `done` are never 1 together | SVA `A_NOT_BOTH` | D5 |
| `done` lasts one clock, except a division by zero started in a done clock | SVA `A_DONE_ONE` | D5 |
| 16 busy clocks, then `done` with `busy` 0 | SVA `A_LATENCY` | D2 |
| Division by zero: `done`, `div0` and `quotient` 0xFFFF in the next clock | SVA `A_DIV0` | D3 |

The two latency assertions skip a start in the clock right after a reset sample, because `rst` changes at the clock edge. The scoreboard still checks that start.

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| U1 | Simple divisions (100/7, 0/5, 7/7, 1000/10, 6/3, 12/4), each waits for done | D2 |
| U2 | All 100 pairs of the edge values 0, 1, 2, 3, 255, 256, 32767, 32768, 65534, 65535, started back to back in the done clock | D2, D3, D4 |
| U3 | Division by zero, then a normal division (`div0` must clear) | D3 |
| U4 | `start` held for 6 and 16 clocks while busy, with changing operands | D4, D6 |
| U5 | Reset in the middle of a division, then a division with the same operands | D1 |
| U6 | Random operands (zero, 1, 0xFFFF, equal, small divisor, any), random gap from 0 to 30 clocks, random reset | all |

## Coverage

| Group | Content |
|---|---|
| `cg_div` | operand relation (a<b, a=b, a>b, b=0), edge operand (a=0, b=1, a=0xFFFF, b=0xFFFF, other) |
| `cg_busy_start` | a start while busy |
| `cg_rst_busy` | a reset while busy |
| `cg_b2b` | a start in the done clock |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `divider_bug_equal.sv` | `t > dvs` instead of `t >= dvs`, an equal partial remainder is not subtracted | `RESULT` check, U1 (7/7, 6/3) |
| 2 | `divider_bug_div0.sv` | `div0` is not cleared by a normal division | `RESULT` check after U3 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.
