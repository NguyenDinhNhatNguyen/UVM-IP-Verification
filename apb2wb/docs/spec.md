# apb2wb specification

This block was written for this repository. The specification below was written before the testbench.

A combinational bridge from an APB master (AMBA APB with `PREADY`, `PSLVERR` and `PSTRB`) to a Wishbone B3 classic master port. Every APB transfer becomes one Wishbone cycle. The bridge adds wait states (the APB access phase lasts until the slave answers) and a timeout of 16 clocks.

## Ports

| Port | Dir | Width | Description |
|---|---|---|---|
| `PCLK`, `PRESETn` | in | 1 | APB clock and asynchronous reset, active low |
| `PADDR` | in | 8 | Address |
| `PSEL`, `PENABLE`, `PWRITE` | in | 1 | APB control |
| `PWDATA`, `PSTRB` | in | 32, 4 | Write data and byte strobes |
| `PRDATA`, `PREADY`, `PSLVERR` | out | 32, 1, 1 | APB response |
| `wb_adr`, `wb_dat_o`, `wb_sel`, `wb_we`, `wb_cyc`, `wb_stb` | out | 8, 32, 4, 1, 1, 1 | Wishbone request |
| `wb_dat_i`, `wb_ack`, `wb_err` | in | 32, 1, 1 | Wishbone response |

## Behavior

The access phase is the clocks where `PSEL` and `PENABLE` are both 1. Its first clock is access clock 0.

| Rule | Description |
|---|---|
| W1 | `wb_cyc` and `wb_stb` are 1 exactly in the access phase. Outside it both are 0 |
| W2 | While `wb_stb` is 1: `wb_adr` = `PADDR`, `wb_dat_o` = `PWDATA`, `wb_sel` = `PSTRB`, `wb_we` = `PWRITE` |
| W3 | `PREADY` is 1 in an access clock when `wb_ack` or `wb_err` is 1 in that clock. `PREADY` is 0 outside the access phase |
| W4 | If neither `wb_ack` nor `wb_err` arrives in access clock 0 to 14, `PREADY` and `PSLVERR` are both 1 in access clock 15 (timeout). The Wishbone cycle ends with the APB access |
| W5 | `PSLVERR` is 1 when `PREADY` is 1 and the transfer ended with `wb_err` or with the timeout. It is 0 in every other clock |
| W6 | `PRDATA` = `wb_dat_i` in the clock where `PREADY` is 1 (a read answered by `wb_ack`) |
| W7 | The wait counter is cleared outside the access phase, so a timeout does not affect the next transfer |

A write that ends with `wb_err` or with the timeout must not change the Wishbone slave. The testbench slave model checks this through the read-back of the same address. The value of `PRDATA` outside a read answered by `wb_ack` is not specified and is not tested.
