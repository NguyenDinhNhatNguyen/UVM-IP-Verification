# sync_fifo specification

This block was written for this repository. The specification below was written before the testbench.

## Parameters and ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `DATA_W` | parameter | | Data width, default 8 |
| `DEPTH` | parameter | | Number of entries, a power of 2, default 16 |
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `wr_en` | input | 1 | Write request |
| `wr_data` | input | `DATA_W` | Write data |
| `rd_en` | input | 1 | Read request (pop) |
| `rd_data` | output | `DATA_W` | Head of the queue (first-word fall-through), meaningful when `empty` is 0 |
| `full` | output | 1 | 1 when `count == DEPTH` |
| `empty` | output | 1 | 1 when `count == 0` |
| `count` | output | `$clog2(DEPTH)+1` | Number of stored entries |
| `overflow` | output | 1 | 1 clock pulse, one clock after a `wr_en` while `full` |
| `underflow` | output | 1 | 1 clock pulse, one clock after a `rd_en` while `empty` |

## Behavior

| Rule | Description |
|---|---|
| R1 | After reset `count = 0`, `empty = 1`, `full = 0`, `overflow = 0`, `underflow = 0` |
| R2 | A write is accepted when `wr_en = 1` and `full = 0` before the clock edge. The data is stored at the tail |
| R3 | A read is accepted when `rd_en = 1` and `empty = 0` before the clock edge. `rd_data` before the edge is the popped value |
| R4 | Data comes out in the order it went in (first in, first out) |
| R5 | A write with `full = 1` is dropped, even when `rd_en = 1` in the same clock. The stored data does not change |
| R6 | A read with `empty = 1` is ignored, even when `wr_en = 1` in the same clock. The write is accepted |
| R7 | When both a write and a read are accepted in the same clock, `count` does not change |
| R8 | `count` is never above `DEPTH`. `full` and `empty` are never both 1 |
| R9 | A dropped write sets `overflow` for one clock in the next clock. A dropped read sets `underflow` the same way |
