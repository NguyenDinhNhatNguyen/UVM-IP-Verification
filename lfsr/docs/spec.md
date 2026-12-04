# lfsr specification

This block was written for this repository. The specification below was written before the testbench.

A 16 bit Fibonacci linear feedback shift register. The tap mask is an input, so the polynomial can change at run time.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `load` | input | 1 | Load `seed` into the register |
| `seed` | input | 16 | Value to load |
| `en` | input | 1 | Advance the register by one step |
| `taps` | input | 16 | Tap mask, bit i set means state bit i is part of the feedback |
| `q` | output | 16 | The state register |

## Behavior

| Rule | Description |
|---|---|
| F1 | A clock edge with `rst = 1` sets `q` to `0x0001`. Reset has priority over `load` and `en` |
| F2 | A clock edge with `rst = 0` and `load = 1` sets `q` to `seed`, except that a `seed` of `0x0000` loads `0x0001`. `load` has priority over `en` |
| F3 | A clock edge with `rst = 0`, `load = 0` and `en = 1` sets `q` to `{q[14:0], fb}` where `fb` is the XOR of all bits of `q & taps` |
| F4 | A clock edge with `rst = 0`, `load = 0` and `en = 0` keeps `q` |
| F5 | With `taps = 0xB400` (the polynomial x^16 + x^14 + x^13 + x^11 + 1) and a non-zero start the sequence has period 65535: after exactly 65535 steps `q` is the start value again, and not earlier |
| F6 | With `taps = 0x0000` the register shifts in zeros and reaches `0x0000` after 16 steps, then stays there |

`q` is a register output, so a change made at a clock edge is visible after that edge.

F5 is a property of the chosen polynomial. It is checked by the testbench, it is not designed into the RTL.
