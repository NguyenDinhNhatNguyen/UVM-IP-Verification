# i2c_master: specification used by the testbench

This is not the vendor specification. The design is third-party RTL, so this document was written from the four RTL files in `dut/`, which were read in full. Where a rule comes from a simulation run and not from the RTL text, it is marked **observed**.

## 1. Design under test

| Item | Value |
|---|---|
| Core | OpenCores `i2c` master by Richard Herveille, Wishbone slave bus, I2C master on an open-drain bus |
| Source | `https://github.com/freecores/i2c`, folder `rtl/verilog`, commit `7a1ae54a00bd63303086d9c7ff6fb4d26bf9f7f7` (2013-10-19, "remove time delay annotations") |
| Files | `i2c_master_top.v` (1.12), `i2c_master_byte_ctrl.v` (1.8), `i2c_master_bit_ctrl.v` (1.14), `i2c_master_defines.v` (1.3), used unchanged |
| Added here | `dut/timescale.v` (one line, the RTL files include it but do not ship it) |
| Not used | The later commit `4ed851d` ("add i2c slave support", 2013) |

Why the older commit: a quick plain Verilog test of the newest revision (with slave support) showed a glitch on the bus right after the START of a transfer: SDA rises again while SCL is still high and falls once more, so the bus sees START, a STOP-like edge, and START again. It appeared at PRER 9, 0x31 and 0x63 (**observed**). In that revision `slave_reset = sta_condition | sto_condition` resets the byte controller (`i2c_master_byte_ctrl.v`, the reset branch of the state machine), which is a likely cause but it was not proven. The commit before the slave support does not show the glitch (**observed**, same quick test). This testbench checks the master only, so the older commit is the one under test.

## 2. Ports

| Port | Dir | Meaning |
|---|---|---|
| `wb_clk_i` | in | Clock |
| `wb_rst_i` | in | Synchronous reset, active high |
| `arst_i` | in | Asynchronous reset, active low in this revision (parameter `ARST_LVL = 0`) |
| `wb_adr_i[2:0]`, `wb_dat_i[7:0]`, `wb_dat_o[7:0]` | in, in, out | Register address and data |
| `wb_we_i`, `wb_stb_i`, `wb_cyc_i` | in | Write enable, strobe, cycle |
| `wb_ack_o` | out | Registered, `ack <= cyc & stb & ~ack`, so one clock high, one clock after the strobe |
| `wb_inta_o` | out | `IF && IEN`, registered |
| `scl_pad_i`, `sda_pad_i` | in | Bus levels |
| `scl_pad_o`, `sda_pad_o` | out | Constant 0 |
| `scl_padoen_o`, `sda_padoen_o` | out | Output enable, active low: 0 pulls the line low, 1 releases it |

## 3. Registers (8 bit)

| Adr | Write | Read | Reset |
|---|---|---|---|
| 0 | PRER low | PRER low | 0xFF |
| 1 | PRER high | PRER high | 0xFF |
| 2 | CTR: bit 7 EN, bit 6 IEN, other bits stored | CTR | 0x00 |
| 3 | TXR | RXR (last received byte) | TXR 0x00 |
| 4 | CR | SR | CR 0x00 |
| 5 | no effect | TXR | |
| 6 | no effect | CR | |
| 7 | no effect | 0x00 (reserved) | |

CR bits: 7 STA, 6 STO, 5 RD, 4 WR, 3 ACK, 0 IACK. SR bits: 7 RxACK, 6 Busy, 5 AL, 1 TIP, 0 IF, other bits 0.

A CR write is accepted only when `CTR.EN = 1`. Bits 7 to 4 of CR clear by themselves when the command is done. Bit 0 clears by itself.

## 4. Behaviour

| Rule | Text | Source |
|---|---|---|
| R1 | After reset PRER = 0xFFFF, CTR = 0, TXR = 0, CR = 0, SR = 0, `wb_inta_o` = 0 | RTL, top |
| R2 | PRER, CTR and TXR read back what was written. Writes to addresses 5, 6, 7 have no effect. Address 7 reads 0 | RTL, top |
| R3 | A CR write with `EN = 0` is ignored: no bus activity, SR stays 0 | RTL, top (`core_en & adr == 4`) |
| R4 | A command with STA starts with a START (or a repeated START when the bus is busy). RD has priority over WR when both are set. A command with STO ends with a STOP. A command with WR sends the 8 bits of TXR, MSB first, then releases SDA for the slave ACK. A command with RD receives 8 bits and drives the ACK slot with the value of CR.ACK (0 is ACK, 1 is NACK) | RTL, byte controller |
| R5 | Every command, also a STOP only command, ends with IF = 1 one clock after the command is done. IF stays 1 until a CR write with IACK = 1. IF is set by the end of the command, so it is 1 after the last bus event | RTL, top |
| R6 | TIP = 1 from the clock after a CR write with RD or WR until the command is done. TIP does not rise for a STOP only command (`tip <= rd \| wr`). Software has to poll IF for such a command | RTL, top |
| R7 | `wb_inta_o` is 1 exactly when IF = 1 and IEN = 1 (registered, one clock after the change) | RTL, top |
| R8 | RxACK holds the level sampled on SDA in the ACK slot of the last byte. After a write it is the slave answer (1 is NACK). After a read it is the value the master drove | RTL, byte controller |
| R9 | Busy is 1 from the START condition seen on the bus until the STOP condition seen on the bus. The detection goes through a glitch filter, so Busy follows the bus a few clocks late | RTL, bit controller. Delay **observed** |
| R10 | AL is 0 while there is no other master and no arbitration problem | RTL, bit controller |
| R11 | One SCL period of a bit is 5 ticks of `PRER + 1` clocks (the idle state and four states), plus a delay while the filtered SCL follows the released SCL (clock synchronization). The delay measured in the runs is given in `README.md` | RTL, bit controller. Delay **observed** |
| R12 | The slave may stretch the clock by holding SCL low. The master waits (`slave_wait`) and the data are still transferred correctly | RTL, bit controller |
| R13 | The pad outputs `scl_pad_o` and `sda_pad_o` are always 0, the lines are driven only through the output enables | RTL |

## 5. Scope and limits

- Checked: master mode, 7 bit addressing (the address is the first byte, 10 bit addressing is software), standard and fast speed are only a matter of PRER.
- PRER values used: 3, 4, 5, 9, 15, 31 and 50. PRER 0, 1, 2 and large values were not run.
- AL is only checked to stay 0. A second master and glitches on the bus are not modelled.
- The slave mode of the newer revision is not part of this design.
- The SCL period check uses a window (R11), not an exact value.
