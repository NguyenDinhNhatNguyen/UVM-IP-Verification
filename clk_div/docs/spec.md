# clk_div specification

This block was written for this repository. The specification below was written before the testbench.

A clock divider with a ratio from 2 to 255. The duty cycle is 50 percent for every ratio, also for odd ratios (the output then changes on the falling edge of `clk` too). The ratio is set through a one register interface.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Input clock |
| `rst` | input | 1 | Synchronous reset, active high |
| `cfg_we` | input | 1 | Write `cfg_div` into the ratio register |
| `cfg_div` | input | 8 | New ratio |
| `clk_out` | output | 1 | Divided clock |

## Behavior

| Rule | Description |
|---|---|
| C1 | A clock edge with `rst = 1` sets the ratio register to 2 and restarts the divider |
| C2 | The effective ratio D is the ratio register, with 0 and 1 treated as 2 |
| C3 | A clock edge with `cfg_we = 1` and `rst = 0` stores `cfg_div` and restarts the divider. The restart starts a new period of `clk_out` at that edge with its high phase: a rising edge of `clk_out` at that edge for an even D, half a clock later for an odd D. If `clk_out` is already high, it stays high |
| C4 | After a restart, every period of `clk_out` lasts exactly D clock periods, from rising edge to rising edge, and the high time is exactly D/2 clock periods (a half integer for an odd D). The first period after a restart is not checked from the previous rising edge, only from its own rising edge |
| C5 | Writes in the middle of a phase are allowed. The old period is cut short by the restart, no other effect |

The value of `clk_out` before the first reset is not specified.
