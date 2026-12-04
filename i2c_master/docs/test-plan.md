# i2c_master: test plan

The rules R1 to R13 are in [spec.md](spec.md). One test, `ic_demo_test`, runs a directed part and then random transfers.

## 1. Checks

| Check | Where | Rules |
|---|---|---|
| Register read-back, reset values, reserved addresses | scoreboard, `REG READ` lines | R1, R2 |
| Expected bus events from every CR write (START, byte, STOP), decoded from SCL and SDA | scoreboard, `BUS` lines | R4 |
| Write byte on the bus equals TXR, ACK bit of a read equals CR.ACK | scoreboard | R4 |
| Slave model received the same bytes as TXR (end to end), slave sent bytes equal the bus bytes and RXR | scoreboard, `SLAVE` lines, `REG READ RXR` | R4, R8 |
| SR: TIP, IF, Busy, RxACK, AL, when the core has settled. TIP must be 1 while bus events of the command are still expected | scoreboard, `SR READ` lines | R5, R6, R8, R9, R10 |
| `wb_inta_o` equals IF and IEN, never high with IEN = 0 | scoreboard | R7 |
| SCL period of every byte inside the window of R11 (not checked when the slave stretches the clock) | scoreboard | R11 |
| SVA: `wb_ack_o` one clock, ack needs a strobe, pad outputs constant 0, outputs not X | `i2c_if` | R13 |

## 2. Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| R1 | Read all 8 registers after reset | R1 |
| R2 | Write and read back PRER, CTR, TXR, write to addresses 5, 6, 7 | R2 |
| R3 | CR write with EN = 0 | R3 |
| R4 | Write transfers of 1, 2, 3, 5 and 8 bytes, corner data (00, FF, A5, 5A, 80, 01, 7F, C3) | R4, R5, R6, R9 |
| R5 | Read transfers of 1, 3 and 6 bytes, last byte NACK with STOP | R4, R8 |
| R6 | Write, repeated START, read | R4 |
| R7 | No slave, wrong address, for write and for read | R4, R8 |
| R8 | Slave NACKs data byte 0, 1 or 2, also in write then read | R4, R8 |
| R9 | Interrupts: IEN = 1 with wait for `wb_inta_o`, IACK clears it, IEN = 0 with IF = 1 | R5, R7 |
| R10 | Clock stretching in write, read and write then read | R12 |
| R11 | PRER sweep 3, 4, 5, 9, 15, 31, 50 with IEN on and off | R11 |
| R12 | Reset after traffic, registers back to reset values, core works again | R1 |
| R13 | 120 random transfers: kind, address, byte count, data, NACK mask, no slave, stretching, PRER, IEN | all |

## 3. Coverage

| Group | Content |
|---|---|
| `cg_xfer` | kind (write, read, write then read), data bytes (0, 1, 2, 3 to 4, 5 and more), outcome (ack, address NACK, data NACK) |
| `cg_cfg` | PRER bins (3, 4 to 9, 10 to 31, 32 and up), IEN on or off, stretched or not |
| `cg_wb` | register address 0 to 7, crossed with read and write |

## 4. Bug injection

`dut/bugs/` has two copies of one RTL file with one changed line each. The run is caught when `UVM_ERROR` is above 0.

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `i2c_master_byte_ctrl_bug.v` | the ACK bit sent by the master is inverted (`core_txd <= ~ack_in` in `ST_ACK`) | ACK bit check of a read byte, slave pairing |
| 2 | `i2c_master_top_bug.v` | IACK does not clear IF (`& ~iack` removed) | SR IF check after IACK, `wb_inta_o` check |

## 5. Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent in the three groups. Bug runs: `UVM_ERROR` above 0.
