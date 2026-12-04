# barrel_shifter specification

This block was written for this repository. The specification below was written before the testbench.

A 32 bit barrel shifter with 4 modes and one pipeline register. One operation can be accepted every clock.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `in_valid` | input | 1 | `data`, `amt` and `mode` of this clock are an operation |
| `data` | input | 32 | Value to shift |
| `amt` | input | 5 | Shift amount, 0 to 31 |
| `mode` | input | 2 | Operation, see below |
| `out_valid` | output | 1 | `result` and `zero` are valid |
| `result` | output | 32 | Result |
| `zero` | output | 1 | 1 when `result` is 0 |

## Modes

| `mode` | Name | `result` |
|---|---|---|
| 0 | SLL | `data` shifted left by `amt`, zeros enter at bit 0 |
| 1 | SRL | `data` shifted right by `amt`, zeros enter at bit 31 |
| 2 | SRA | `data` shifted right by `amt`, copies of bit 31 of `data` enter at the top |
| 3 | ROL | `data` rotated left by `amt`, the bits leaving at the top enter at bit 0 |

With `amt = 0` the result is `data` in every mode.

## Behavior

| Rule | Description |
|---|---|
| B1 | After reset `out_valid = 0` |
| B2 | `out_valid` is `in_valid` delayed by 1 clock. An operation accepted at a clock edge shows its result 1 clock later |
| B3 | `result` follows the table above, for every `data`, `amt` and `mode` |
| B4 | `zero` is 1 exactly when `result` is 0 |
| B5 | One operation per clock can be accepted, with no gap needed between operations |

The values of `result` and `zero` while `out_valid = 0` are not specified and not checked.
