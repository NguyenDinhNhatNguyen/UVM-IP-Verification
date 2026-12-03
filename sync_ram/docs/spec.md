# sync_ram specification

This block was written for this repository. The specification below was written before the testbench.

A simple dual-port synchronous RAM: one write port and one read port, 32 words of 8 bits, one clock.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `wr_en` | input | 1 | Write enable |
| `wr_addr` | input | 5 | Write address |
| `wr_data` | input | 8 | Write data |
| `rd_en` | input | 1 | Read enable |
| `rd_addr` | input | 5 | Read address |
| `rd_data` | output | 8 | Read data, registered |
| `rd_valid` | output | 1 | `rd_data` holds the result of a read |

There is no reset. The content of the memory after power-up is not specified.

## Behavior

| Rule | Description |
|---|---|
| S1 | A write (`wr_en = 1` at a clock edge) stores `wr_data` at `wr_addr` |
| S2 | A read (`rd_en = 1` at a clock edge) loads `rd_data` with the content of `rd_addr` and `rd_valid` is 1 in the next clock. With `rd_en = 0` at the edge, `rd_valid` is 0 in the next clock and `rd_data` is not specified |
| S3 | A read of an address written at an earlier clock edge returns the written data |
| S4 | A read and a write to the same address at the same clock edge: the read returns the old content (read first), and a later read returns the new data |
| S5 | A write to one address never changes the content of another address |
| S6 | Reading an address that was never written is not specified and not checked |
