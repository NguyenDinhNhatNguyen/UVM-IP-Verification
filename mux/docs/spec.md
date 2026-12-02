# mux specification

This block was written for this repository (module name `dut`). The specification below was written before the testbench.

A serializing mux. A request carries a 2 bit channel and a 32 bit word. Requests wait in a queue. Each word leaves as 4 bytes, one byte per clock, on the output line of its channel.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `in_req` | input | 1 | Request. The testbench never raises it while `q_full` is 1 |
| `in_chan` | input | 2 | Channel of the request |
| `in_data` | input | 32 | Data of the request |
| `q_full` | output | 1 | The queue cannot take a request |
| `valid` | output | 1 | The output beat is valid |
| `out_chan` | output | 2 | Channel of the word being sent |
| `out_data0` to `out_data3` | output | 8 | Output byte lines, one per channel |

## Behavior

| Rule | Description |
|---|---|
| M1 | After reset `valid = 0` and `q_full = 0` |
| M2 | A request is accepted when `in_req = 1` and `q_full = 0` before the clock edge. The pair (`in_chan`, `in_data`) is queued |
| M3 | `q_full = 1` exactly when 6 accepted words are outstanding. A word is outstanding from the clock edge that accepts it until the clock edge that ends its fourth beat |
| M4 | Words leave in the order they were accepted |
| M5 | Each word takes 4 clocks with `valid = 1`. In beat k (k = 0 to 3) the output carries byte `in_data[31-8k : 24-8k]` (most significant byte first) on `out_data<channel>`. The other 3 byte lines are 0 and `out_chan` is the channel of the word |
| M6 | `valid` is high in runs whose length is a multiple of 4. A run holds one word or several words back to back |
| M7 | When words are outstanding and `valid = 0`, `valid` rises within 4 clocks |

The values of `out_chan` and `out_data0` to `out_data3` while `valid = 0` are not specified and are not checked.
