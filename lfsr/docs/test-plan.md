# lfsr test plan

The rules F1 to F6 are in [spec.md](spec.md). One test, `lf_demo_test`, runs a directed part and then random clocks.

## Checks

| Check | Where | Rules |
|---|---|---|
| `q` equals the model state at every clock (the model advances one step per clock from the sampled inputs) | scoreboard, `STATE` lines | F1 to F4, F6 |
| After a load or reset with `taps = 0xB400`, the state returns to the start value after exactly 65535 steps and not earlier | scoreboard, `PERIOD` line | F5 |
| `q` is never X after the first reset | SVA `A_Q_KNOWN` | F1 |
| `q` after a clock with `rst` is `0x0001` | SVA `A_RESET_VALUE` | F1 |
| `q` is unchanged after a clock with `load = 0` and `en = 0` | SVA `A_HOLD` | F4 |

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| U1 | Reset value, then 20 steps with `taps = 0xB400` | F1, F3 |
| U2 | Hold for 5 clocks | F4 |
| U3 | Load `0xACE1` and step; load `0xFFFF`, `0x0001`, `0x8000` | F2, F3 |
| U4 | Load `0x0000` gives `0x0001` | F2 |
| U5 | `load` and `en` in the same clock | F2 |
| U6 | Reset in the middle of a run, also with `load` and `en` set | F1 |
| U7 | A full period: load `0x0001`, 65540 steps with `taps = 0xB400` | F5 |
| U8 | `taps = 0x0000` until the register is 0 and stays | F6 |
| U9 | Other tap masks (`0xD008`, `0x0001`, `0xFFFF`) | F3 |
| U10 | Random `load`, `en`, `seed`, `taps` and `rst` | all |

## Coverage

| Group | Content |
|---|---|
| `cg_lf` | control (idle, load, step, load with step), taps (`0xB400`, `0x0000`, other), seed at a load (0, 1, `0xFFFF`, other), the cross of control with taps, reset seen |
| `cg_period` | one full period seen |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `lfsr_bug_seed0.sv` | a seed of 0 loads 0 | `STATE` check after U4 |
| 2 | `lfsr_bug_prio.sv` | `en` has priority over `load` | `STATE` check after U5 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.
