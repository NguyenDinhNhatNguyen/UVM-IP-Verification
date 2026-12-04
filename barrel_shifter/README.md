# barrel_shifter: 32 bit barrel shifter testbench

UVM testbench for a 32 bit barrel shifter with four modes (shift left, shift right, arithmetic shift right, rotate left) and one pipeline register, written for this repository (`dut/barrel_shifter.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard.

## Architecture

```
bs_demo_seq -> bs_driver (reset, one operation or idle clock per item) -> barrel_shifter
bs_monitor samples every clock -> bs_sb (reference function, 1 clock delay, coverage)
bs_if: SVA A_LATENCY, A_NO_VALID_WITHOUT_INPUT, A_ZERO_FLAG, A_OUTPUT_KNOWN
```
The scoreboard computes the expected result of every operation with the 64 bit word `{data, data}` for the rotate and with the SystemVerilog shift operators for the rest, a different method from the five shifter stages of the RTL. It compares `result` and `zero` one clock after the operation and checks `out_valid`.

## Test

`bs_demo_test`: every mode and every shift amount 0 to 31 on five patterns back to back, zero data, single operations with idle clocks, then random operations at two valid densities. Plusarg `+NUM_RAND=<n>` sets the random clocks (default 400).

## Run

```
cd sim
./run_questa.sh bs_demo_test
BUG=1 ./run_questa.sh bs_demo_test      # ROL rotates right
BUG=2 ./run_questa.sh bs_demo_test      # SRA fills with zeros
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `bs_demo_test`, 15 random seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log: results 925, matched 925, mismatched 0, cg_bs 100.0% | `results/bs_demo_test.log` |
| `BUG=1`: ROL rotates right | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 192, matched 733, mismatched 192 | `results/bs_demo_test_bug1.log` |
| `BUG=2`: SRA fills with zeros | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 123, matched 802, mismatched 123 | `results/bs_demo_test_bug2.log` |

The two bug logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between.

## Limits

One shift amount and mode per clock, no stall or back-pressure. The assertion pass counts were not collected. Not run on the course server.
