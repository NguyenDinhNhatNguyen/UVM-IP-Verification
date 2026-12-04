# i2c_master: OpenCores I2C master testbench

UVM testbench for the OpenCores I2C master core (Richard Herveille): a Wishbone slave side on the CPU and an open-drain I2C bus on the other. The RTL is third-party (see [../LICENSE-NOTES.md](../LICENSE-NOTES.md)). The specification in [docs/spec.md](docs/spec.md) was derived from the RTL, because there is no vendor specification in the repository, and the test plan is in [docs/test-plan.md](docs/test-plan.md).

## Which RTL

`dut/` holds the commit `7a1ae54a` of `freecores/i2c` (2013-10-19), the last one before the slave-mode patch. The newest revision was tried first. A quick plain Verilog test showed a glitch right after the START of a transfer (SDA rises again while SCL is high, then falls), so the older commit is the one under test. Details and the limits of that finding are in section 1 of [docs/spec.md](docs/spec.md).

## Architecture

```
ic_demo_seq -> ic_driver (Wishbone: reset, register write and read, poll TIP or IF, wait for wb_inta_o) -> i2c_master_top
                                                         scl / sda: tri1 bus, open drain
ic_slave (slave model on the bus: ACK, NACK, read data, clock stretching) <-> i2c_master_top
ic_monitor samples every clock -> ic_sb   (register model, expected bus events from every CR write, bus decoder,
ic_slave items          -------->  ic_sb    slave pairing, SR and wb_inta_o checks, SCL period, coverage)
i2c_if: SVA A_ACK_ONE_CLOCK, A_ACK_NEEDS_STB, A_PAD_OUT_LOW, A_OUTPUTS_KNOWN
```
The scoreboard turns every CR write into the list of bus events that must follow (START, byte, STOP) and decodes SCL and SDA on its own. A byte on the bus must equal TXR, the ACK bit of a read must equal CR.ACK, and the slave model must have received the same bytes (end to end), and what it sent must be what RXR returns. SR (TIP, IF, Busy, RxACK, AL) and `wb_inta_o` are checked when the core has had time to settle. TIP must be 1 while bus events of the command are still expected.

## Test

`ic_demo_test`: reset values, register read-back, CR ignored with EN = 0, write transfers of 1 to 8 bytes, read transfers, write then repeated START then read, no slave and wrong address, slave NACK on a data byte, interrupts with IEN on and off, clock stretching, PRER sweep (3, 4, 5, 9, 15, 31, 50), reset after traffic, then random transfers. Plusarg `+NUM_RAND=<n>` sets the random transfers (default 120).

## Run

```
cd sim
./run_questa.sh ic_demo_test
BUG=1 ./run_questa.sh ic_demo_test      # the ACK bit sent by the master is inverted
BUG=2 ./run_questa.sh ic_demo_test      # IACK does not clear the interrupt flag
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`. One run takes about 16 seconds with Questa 10.2c.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `ic_demo_test`, 30 seeds (1 to 30, 120 random transfers) | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100% in `cg_xfer`, `cg_cfg` and `cg_wb`. The stored log is seed 1 with `+NUM_RAND=12`: transfers 50, bus write bytes 138, bus read bytes 49, bus errors 0, slave pairs ok 187 and bad 0, register reads ok 68 and bad 0, SR checked 573 and bad 0, `wb_inta_o` errors 0, SCL period ok 1304 and bad 0 | `results/ic_demo_test.log` |
| `BUG=1`: master ACK bit inverted | caught in 8 of 8 seeds. Stored log (seed 1, `+NUM_RAND=12`): `UVM_ERROR` 784, bus errors 116, slave pairs bad 71, SR bad 586 | `results/ic_demo_test_bug1.log` |
| `BUG=2`: IACK does not clear IF | caught in 8 of 8 seeds. Stored log (seed 1, `+NUM_RAND=12`): `UVM_ERROR` 244, SR bad 187, `wb_inta_o` errors 57 | `results/ic_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 260 lines and the last 45 lines of the run, with a marker line in between.

The SCL period of a bit is `5 * (PRER + 1)` clocks plus a delay of the filtered SCL. In the runs that delay was 5 to 23 clocks (PRER 3 to 50, no stretching), the scoreboard accepts `0` to `PRER + 16` clocks. This window is the checker's choice, not a number from the RTL.

## Limits

- Master mode only, 7 bit addressing. PRER 0, 1, 2 and large values were not run.
- AL (arbitration lost) is only checked to stay 0. There is no second master and no glitch injection.
- The newer revision of the core with slave support is not tested.
- Not run on the course server (Questa 2021.2), and not run with Xcelium.
- The assertion pass counts were not collected.
