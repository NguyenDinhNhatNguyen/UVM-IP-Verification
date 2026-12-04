# axil_regfile specification

This block was written for this repository. The specification below was written before the testbench.

An AXI4-Lite slave with four 32 bit registers, byte write strobes and error responses. One write and one read can be in flight at the same time. Several outstanding transactions of the same kind are not supported (the ready signals stay low until the response is taken).

## Ports

The five AXI4-Lite channels, with the signal names of the AXI specification in lower case. `awaddr` and `araddr` are 8 bits wide, `wdata` and `rdata` 32 bits, `wstrb` 4 bits, `bresp` and `rresp` 2 bits. `clk` is the clock, `rst` the synchronous reset, active high.

## Registers

| Address | Name | Access | Reset | Description |
|---|---|---|---|---|
| 0x00 | `REG0` | RW | 0 | 32 bit |
| 0x04 | `REG1` | RW | 0 | 32 bit |
| 0x08 | `REG2` | RW | 0 | 32 bit |
| 0x0C | `ID` | RO | 0x12345678 | Constant |

Address bits [1:0] are ignored. Addresses 0x10 and above are not mapped.

## Behavior

| Rule | Description |
|---|---|
| A1 | After reset the registers are as in the table, `bvalid` and `rvalid` are 0 |
| A2 | A write needs one AW handshake and one W handshake, in any order or at the same time. `awready` and `wready` are independent. After both handshakes, `bvalid` is 1 within 4 clocks of the last one |
| A3 | A write to `REG0` to `REG2` changes only the bytes whose `wstrb` bit is 1 and answers `bresp` = OKAY (0). A write to `ID` or to an unmapped address changes nothing and answers `bresp` = SLVERR (2). Both the AW and the W handshake are still taken |
| A4 | A read to a mapped address answers `rresp` = OKAY and `rdata` = the register. A read to an unmapped address answers `rresp` = SLVERR and `rdata` = 0 |
| A5 | After an AR handshake, `rvalid` is 1 within 3 clocks. Response and data stay stable while the valid is 1 and the ready is 0 |
| A6 | While `bvalid` is 1 and the write response is not taken, no new AW or W handshake is accepted. While `rvalid` is 1 and the read response is not taken, no new AR handshake is accepted |
| A7 | Master side: a valid signal stays 1, with a stable address, data and strobe, until the matching ready (checked by SVA on the stimulus) |

The value of a register read at the same time as a write to the same register is not specified, and is not tested.
