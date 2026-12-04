# divider specification

This block was written for this repository. The specification below was written before the testbench.

A 16 bit unsigned divider. A division takes 16 clocks. The inputs are read once, when the division starts.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `start` | input | 1 | Start a division, accepted only when `busy` is 0 |
| `dividend` | input | 16 | Numerator |
| `divisor` | input | 16 | Denominator |
| `busy` | output | 1 | 1 while a division runs |
| `done` | output | 1 | 1 for one clock when a result is ready |
| `quotient` | output | 16 | Result, valid while `done` is 1 |
| `remainder` | output | 16 | Result, valid while `done` is 1 |
| `div0` | output | 1 | 1 when the result is from a division by zero, valid while `done` is 1 |

Outputs are register outputs: a change made at a clock edge is visible after that edge. A "sample" in this document is the value seen at a rising edge, before the edge.

## Behavior

| Rule | Description |
|---|---|
| D1 | A clock edge with `rst = 1` sets `busy`, `done`, `div0`, `quotient` and `remainder` to 0. It also stops a running division |
| D2 | `start = 1` with `busy = 0`, `rst = 0` and `divisor != 0` is accepted. `busy` is 1 in the next 16 samples. In the 17th sample after the start sample `done` is 1 and `busy` is 0. `quotient = dividend / divisor` and `remainder = dividend % divisor` of the values sampled with `start`. `div0` is 0 |
| D3 | `start = 1` with `busy = 0`, `rst = 0` and `divisor = 0` is accepted. `busy` stays 0. In the next sample `done` is 1, `quotient = 0xFFFF`, `remainder = dividend` and `div0 = 1` |
| D4 | `start = 1` with `busy = 1` is ignored. A new start in the sample where `done = 1` is accepted, because `busy` is 0 |
| D5 | `done` is 1 for exactly one sample per accepted start (a division by zero started in a done sample gives a second done sample right after). `busy` and `done` are never 1 together |
| D6 | The operand inputs may change at any time after the start sample. They do not change the running division |
