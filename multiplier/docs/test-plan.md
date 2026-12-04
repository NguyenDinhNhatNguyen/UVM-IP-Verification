# multiplier test plan

The rules M1 to M4 are in [spec.md](spec.md). One test, `mu_demo_test`, runs a directed part and then random operations.

## Checks

| Check | Where | Rules |
|---|---|---|
| `out_valid` equals the model (the operation accepted 3 clocks earlier) | scoreboard | M1, M2, M4 |
| `p` equals the product computed in a 64 bit variable from the sign extended operands, while `out_valid` is 1 | scoreboard, `RESULT` lines | M3 |
| `out_valid` is `in_valid` delayed by 3 clocks, in both directions | SVA `A_LATENCY`, `A_NO_VALID_WITHOUT_INPUT` | M2 |
| `p` is never X while `out_valid` is 1 | SVA `A_OUTPUT_KNOWN` | M3 |

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| U1 | All 36 pairs of 0, 1, -1, -32768, 32767, 1234, back to back | M3, M4 |
| U2 | Signs: all four sign combinations, -300 * -300, -32768 * -32768, 32767 * -32768 | M3 |
| U3 | Single operations separated by 1 to 4 idle clocks with garbage operands | M2 |
| U4 | Random operations at valid density 50 and 90 percent | all |

## Coverage

| Group | Content |
|---|---|
| `cg_mu` | class of `a` and of `b` (0, 1, -1, -32768, 32767, other), their cross, sign of the product (negative, zero, positive) |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `multiplier_bug_neg.sv` | two negative operands are multiplied as unsigned numbers | `RESULT` check, U1 and U2 |
| 2 | `multiplier_bug_msb.sv` | bit 31 of the product is lost | `RESULT` check on every negative product |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.

## Limits

The reset is applied only at the start of the run, so the pipeline flush of rule M1 is not tested.
