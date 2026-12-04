# multiplier specification

This block was written for this repository. The specification below was written before the testbench.

A 16 x 16 signed multiplier with 3 pipeline stages. One operation can be accepted every clock.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `in_valid` | input | 1 | `a` and `b` of this clock are an operation |
| `a` | input | 16 | Signed multiplicand, two's complement |
| `b` | input | 16 | Signed multiplier, two's complement |
| `out_valid` | output | 1 | `p` is valid |
| `p` | output | 32 | Signed product, `a * b`, exact (it always fits in 32 bits) |

## Behavior

| Rule | Description |
|---|---|
| M1 | After reset `out_valid = 0`. A reset drops the operations still in the pipeline |
| M2 | `out_valid` is `in_valid` delayed by 3 clocks. An operation accepted at a clock edge shows its product 3 clocks later |
| M3 | `p = a * b` as signed numbers, for every `a` and `b` (for example -32768 * -32768 = 1073741824) |
| M4 | One operation per clock can be accepted, with no gap needed between operations |

The value of `p` while `out_valid = 0` is not specified and not checked.
