# ahb2apb specification

This block was written for this repository. The specification below was written before the testbench.

An AHB-Lite slave that drives one APB master port. Every AHB transfer becomes one APB transfer. Only 32 bit single transfers are built: `HSIZE`, `HBURST`, `HPROT` and `HMASTLOCK` are not used, and every beat of a burst is a separate APB transfer. The wait states of the APB slave (`PREADY`) become wait states of the AHB transfer. `PSLVERR` becomes the two cycle AHB ERROR response.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `HCLK` | input | 1 | Clock |
| `HRESETn` | input | 1 | Asynchronous reset, active low |
| `HSEL` | input | 1 | This slave is selected |
| `HADDR` | input | 8 | Address (only 8 bits are built) |
| `HTRANS` | input | 2 | 0 IDLE, 1 BUSY, 2 NONSEQ, 3 SEQ |
| `HWRITE` | input | 1 | 1 write, 0 read |
| `HWDATA` | input | 32 | Write data of the data phase |
| `HREADY` | input | 1 | The bus is ready: the transfer in its data phase is complete (the bus is the OR of the `HREADYOUT` of the slaves, here the `HREADYOUT` of this block) |
| `HRDATA` | output | 32 | Read data |
| `HREADYOUT` | output | 1 | 0 inserts wait states |
| `HRESP` | output | 1 | 0 OKAY, 1 ERROR |
| `PADDR` | output | 8 | APB address |
| `PSEL`, `PENABLE`, `PWRITE` | output | 1 | APB control |
| `PWDATA` | output | 32 | APB write data |
| `PRDATA` | input | 32 | APB read data |
| `PREADY`, `PSLVERR` | input | 1 | APB response |

## Behavior

An address phase is the clock where `HSEL` = 1, `HTRANS` is 2 or 3 and `HREADY` = 1 (the values before the edge). The data phase of that transfer starts at the next clock.

| Rule | Description |
|---|---|
| H1 | After reset `HREADYOUT` = 1, `HRESP` = 0, `PSEL` = 0, `PENABLE` = 0 |
| H2 | With `HTRANS` = IDLE or BUSY, or `HSEL` = 0, nothing is started. Such an address phase is always answered with `HREADYOUT` = 1 and OKAY |
| H3 | At an accepted address phase `HADDR` and `HWRITE` are stored. In the next clock (the data phase) `HREADYOUT` = 0 and the APB setup phase runs: `PSEL` = 1, `PENABLE` = 0, `PADDR` = the stored address, `PWRITE` = the stored `HWRITE`, `PWDATA` = `HWDATA` of this clock (write data) |
| H4 | The clock after the setup is the APB access phase: `PSEL` = 1, `PENABLE` = 1, `PADDR`, `PWRITE` and (for a write) `PWDATA` stay stable. It lasts until the clock where `PREADY` = 1 |
| H5 | At the clock after an access with `PREADY` = 1 and `PSLVERR` = 0: `PSEL` = 0, `HREADYOUT` = 1, `HRESP` = 0 and, for a read, `HRDATA` = the `PRDATA` of the clock where `PREADY` was 1. This clock is also the address phase of the next transfer, which can be accepted (back to back transfers) |
| H6 | After an access with `PREADY` = 1 and `PSLVERR` = 1 the response is ERROR in two clocks: first `HRESP` = 1 with `HREADYOUT` = 0, then `HRESP` = 1 with `HREADYOUT` = 1, then OKAY. `PSEL` is 0 from the first of these clocks. The master cancels the next address phase after it sees the first clock, so an address phase in the second clock is not accepted |
| H7 | `HRDATA` is not specified outside the clock of H5 |

The wait states are not limited: the bridge waits for `PREADY` without a timeout. `PWDATA` of a read is not specified.
