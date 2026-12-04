# debouncer test plan

The rules B1 to B5 are in [spec.md](spec.md). One test, `db_demo_test`, runs a directed part and then random segments.

## Checks

| Check | Where | Rules |
|---|---|---|
| `dout`, `rise` and `fall` equal the model at every clock (the model delays `din` by 2 clocks and counts the clocks where it differs from `dout`) | scoreboard, `CLOCK` lines | B1 to B5 |
| `dout`, `rise` and `fall` are never X after the first reset | SVA `A_KNOWN` | B1 |
| `rise` is 1 exactly where `dout` goes 0 to 1 | SVA `A_RISE` | B4 |
| `fall` is 1 exactly where `dout` goes 1 to 0 | SVA `A_FALL` | B4 |

The two edge assertions skip the two clocks after a reset sample, because `rst` changes at the clock edge. The scoreboard still checks them.

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| U1 | A clean press of 30 clocks and a release | B3, B4 |
| U2 | High pulses of 1 to 12 clocks from a low level | B3 |
| U3 | Low pulses of 1 to 12 clocks from a high level | B3 |
| U4 | Bounces (random toggling for 10 and 20 clocks) and then a stable level | B3 |
| U5 | Reset while counting, and while `dout` is 1, with `din` kept high | B1, B5 |
| U6 | Random segments of constant `din` (length 1 to 40), random reset | all |

## Coverage

| Group | Content |
|---|---|
| `cg_filt` | length of a filtered pulse (1, 2 to 6, 7 clocks) crossed with the direction of the pending change |
| `cg_acc` | an accepted rise and an accepted fall |
| `cg_rst` | a reset while the count is running |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `debouncer_bug_thresh.sv` | the output changes after 7 clocks instead of 8 | `CLOCK` check, U1 (and a pulse of 7 clocks in U2, U3) |
| 2 | `debouncer_bug_fall.sv` | `fall` is never 1 | `CLOCK` check and `A_FALL`, U1 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.
