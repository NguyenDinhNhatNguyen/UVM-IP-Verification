# debouncer specification

This block was written for this repository. The specification below was written before the testbench.

A debouncer for one input with a filter time of N = 8 clocks (a parameter of the RTL, 8 in all runs). It also gives a one clock pulse for each edge of the filtered signal.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `din` | input | 1 | Raw input, for example a button. Asynchronous source, sampled by two flops |
| `dout` | output | 1 | Filtered level |
| `rise` | output | 1 | One clock pulse when `dout` goes from 0 to 1 |
| `fall` | output | 1 | One clock pulse when `dout` goes from 1 to 0 |

Outputs are register outputs: a change made at a clock edge is visible after that edge. A "sample" in this document is the value seen at a rising edge, before the edge.

## Behavior

| Rule | Description |
|---|---|
| B1 | A clock edge with `rst = 1` sets `dout`, `rise` and `fall` to 0 and clears the filter. The input is treated as 0 for the two clocks after the reset |
| B2 | `din` passes through two flops. The filter works on the output of the second flop, which is `din` delayed by 2 clocks |
| B3 | `dout` takes the value of the delayed input only after that value has been different from `dout` at N = 8 clocks in a row. One clock where it is equal to `dout` restarts the count. A pulse of `din` shorter than 8 clocks, in either direction, never reaches `dout` |
| B4 | `rise` is 1 in exactly the sample where `dout` goes from 0 to 1, `fall` in exactly the sample where `dout` goes from 1 to 0. They are never 1 together |
| B5 | A reset in the middle of a count drops the count. A `din` that stays at the changed level after the reset has to be stable for the full 8 clocks again |
