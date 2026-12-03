# alu specification

This block was written for this repository. The specification below was written before the testbench.

An 8 bit ALU with 8 operations and a 2 stage pipeline. One operation can be accepted every clock.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `in_valid` | input | 1 | The operands of this clock are an operation |
| `a`, `b` | input | 8 | Operands |
| `op` | input | 3 | Operation, see below |
| `out_valid` | output | 1 | The result is valid |
| `result` | output | 8 | Result |
| `zero`, `carry`, `ovf` | output | 1 | Flags |

## Operations

| `op` | Name | `result` | `carry` | `ovf` |
|---|---|---|---|---|
| 0 | ADD | `a + b` (8 bit) | carry out of bit 7 | signed overflow of the addition |
| 1 | SUB | `a - b` (8 bit) | borrow, 1 when `a < b` (unsigned) | signed overflow of the subtraction |
| 2 | AND | `a & b` | 0 | 0 |
| 3 | OR | `a \| b` | 0 | 0 |
| 4 | XOR | `a ^ b` | 0 | 0 |
| 5 | SHL | `a << b[2:0]` | last bit shifted out (0 when `b[2:0] = 0`) | 0 |
| 6 | SHR | `a >> b[2:0]`, logical | last bit shifted out (0 when `b[2:0] = 0`) | 0 |
| 7 | SLT | 1 when `a < b` signed, else 0 | 0 | 0 |

`zero` is 1 when `result` is 0, for every operation.

## Behavior

| Rule | Description |
|---|---|
| L1 | After reset `out_valid = 0` |
| L2 | `out_valid` is `in_valid` delayed by 2 clocks. An operation accepted at a clock edge shows its result 2 clocks later |
| L3 | `result` follows the table above, for every pair of operands |
| L4 | `zero`, `carry`, `ovf` follow the table above |
| L5 | One operation per clock can be accepted, with no gap needed between operations |

The values of `result` and the flags while `out_valid = 0` are not specified and not checked.
