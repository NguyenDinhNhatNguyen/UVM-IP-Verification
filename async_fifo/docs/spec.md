# async_fifo specification

This block was written for this repository. The specification below was written before the testbench.

An asynchronous FIFO: the write port and the read port have independent clocks. Gray coded pointers cross the clock domains through 2 flip-flop synchronizers. The read side is first-word fall-through.

## Parameters and ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `DATA_W` | parameter | | Data width, default 8 |
| `ADDR_W` | parameter | | Address width, `DEPTH = 2^ADDR_W`, default 4 (16 entries) |
| `wr_clk` | input | 1 | Write clock |
| `wr_rst_n` | input | 1 | Asynchronous reset of the write domain, active low |
| `wr_en`, `wr_data` | input | 1, `DATA_W` | Write request and data, in the `wr_clk` domain |
| `full` | output | 1 | The FIFO cannot take a word, in the `wr_clk` domain, registered |
| `rd_clk` | input | 1 | Read clock |
| `rd_rst_n` | input | 1 | Asynchronous reset of the read domain, active low |
| `rd_en` | input | 1 | Read request (pop), in the `rd_clk` domain |
| `rd_data` | output | `DATA_W` | Head of the queue (first-word fall-through), valid when `empty` is 0 |
| `empty` | output | 1 | The FIFO has no word to read, in the `rd_clk` domain, registered |

## Behavior

| Rule | Description |
|---|---|
| Q1 | During reset `empty = 1` and `full = 0` |
| Q2 | A write is accepted when `wr_en = 1` and `full = 0` before a `wr_clk` edge. A write with `full = 1` is dropped |
| Q3 | A read is accepted when `rd_en = 1` and `empty = 0` before a `rd_clk` edge. `rd_data` before that edge is the popped word. A read with `empty = 1` is ignored |
| Q4 | Words leave in the order they were accepted. No word is lost, duplicated or changed, for any ratio of the two clock frequencies |
| Q5 | The flags are conservative: `full` is 1 whenever the FIFO holds `DEPTH` words, and `empty` is 1 whenever it holds none. So a write is never accepted into a full FIFO and a read never accepted from an empty one |
| Q6 | The flags are not early for long: after a word is written into an empty FIFO, `empty` falls within 4 read clocks. After a word is read from a full FIFO, `full` falls within 4 write clocks |
| Q7 | The Gray coded write pointer and read pointer change by at most one bit per clock of their own domain |
| Q8 | The FIFO holds `DEPTH` words when it is full (the whole depth is usable) |

The words in the FIFO are counted at the instants of the clock edges. Because the two clocks are independent, a read and a write at exactly the same time are avoided in the tests by an offset between the clocks.
