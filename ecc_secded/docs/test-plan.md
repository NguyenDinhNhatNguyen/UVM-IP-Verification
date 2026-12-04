# ecc_secded test plan

The rules E1 to E7 are in [spec.md](spec.md). One test, `ec_demo_test`, runs a directed part and then random operations. The reference model in the scoreboard is a function of the operands. It builds the codeword from a table of the data positions and the parity masks, and it checks every decode result against that function with a one clock delay.

## Checks

| Check | Where | Rules |
|---|---|---|
| `out_valid` is `in_valid` of the clock before, 0 after a reset | scoreboard, SVA `A_LATENCY`, `A_NO_VALID_WITHOUT_INPUT` | E1, E2 |
| `out_code` of an encode equals the reference codeword | scoreboard, `RESULT` lines | E3 |
| `out_data`, `sec`, `ded`, `pos` of a decode equal the reference (`out_data` is not compared for a double error) | scoreboard, `RESULT` lines | E4 to E7 |
| No X on the valid outputs of the operation, `sec` and `ded` never both 1, `pos` at most 38 | SVA `A_OUTPUT_KNOWN`, `A_SEC_DED_EXCL`, `A_POS_RANGE` | E5, E6 |

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| U1 | Encode of corner and walking patterns (0, all ones, one bit set in each of the 32 positions) | E3 |
| U2 | Decode of the same codewords without error | E4 |
| U3 | Every single bit flip, all 39 indexes, on three data patterns | E5 |
| U4 | Every pair of flipped bits (741 pairs) on one pattern | E6, E7 |
| U5 | Single operations separated by idle clocks with garbage operands | E2 |
| U6 | Random encode and decode with 0, 1 or 2 flipped bits, two valid densities | all |

## Coverage

| Group | Content |
|---|---|
| `cg_ec` | kind of operation (encode, decode without error, decode single, decode double), position of the single error (all 39 indexes), data class of an encode (zero, all ones, other) |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `ecc_secded_bug_fix.sv` | a single error at position 38 is reported but not corrected | `RESULT` check after U3 |
| 2 | `ecc_secded_bug_ded.sv` | a double error is reported as a corrected single error (`sec` = 1, `ded` = 0) | `RESULT` check after U4 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.
