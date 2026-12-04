# ecc_secded: SECDED encoder and decoder testbench

UVM testbench for a single error correcting, double error detecting code (extended Hamming, 32 data bits in a 39 bit codeword) with encode and decode operations and one pipeline register, written for this repository (`dut/ecc_secded.sv`). The specification in [docs/spec.md](docs/spec.md) and the test plan in [docs/test-plan.md](docs/test-plan.md) were written before the testbench. The RTL is mine, so the checks verify the design against the specification I defined, not against an outside standard. The codeword layout is the one of the specification, it is not claimed to match any commercial ECC block.

## Architecture

```
ec_demo_seq -> ec_driver (one operation per clock: encode or decode, with garbage operands on idle clocks) -> ecc_secded
ec_monitor samples every clock -> ec_sb (reference model ec_ref, expected output delayed by 1 clock, coverage)
ec_if: SVA A_LATENCY, A_NO_VALID_WITHOUT_INPUT, A_OUTPUT_KNOWN, A_DEC_KNOWN, A_SEC_DED_EXCL, A_POS_RANGE
```
The reference model `ec_ref` (in `tb/tlm/ec_tlm.sv`) builds the codeword from a table of the 32 data positions and the parity masks. The RTL uses loops over the positions instead, so the two are written differently. The sequence also uses `ec_ref` to build the codewords it corrupts.

## Test

`ec_demo_test`: encode of corner and walking patterns, decode without error, every single bit flip (all 39 indexes) on three patterns, every pair of flipped bits (741 pairs), single operations with idle clocks, then random operations with 0, 1 or 2 flipped bits. Plusarg `+NUM_RAND=<n>` sets the random clocks (default 400).

## Run

```
cd sim
./run_questa.sh ec_demo_test
BUG=1 ./run_questa.sh ec_demo_test      # a single error at position 38 is not corrected
BUG=2 ./run_questa.sh ec_demo_test      # a double error is reported as a corrected single error
```

A run passes when `UVM_ERROR` is 0 and the line `simulator errors (assertion failures)` is 0. Assertion failures are reported by the simulator and are not counted in `UVM_ERROR`.

## Results (Questa 10.2c)

| Run | Result | Log |
|---|---|---|
| `ec_demo_test`, 15 seeds | all passed: `UVM_ERROR` 0, no assertion failure, coverage 100%. The stored log (seed 1): results 1220, all matched, encodes 125, single errors 166, double errors 780 | `results/ec_demo_test.log` |
| `BUG=1`: position 38 not corrected | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 3 (one per directed pattern) | `results/ec_demo_test_bug1.log` |
| `BUG=2`: double error reported as corrected | caught in 5 of 5 seeds. Stored log: `UVM_ERROR` 780 (every double error) | `results/ec_demo_test_bug2.log` |

All three logs are cut for the repository: the first 200 lines and the last 40 lines of the run, with a marker line in between. The summary line is in the kept end.

## Limits

Three or more flipped bits are not specified and not tested. `out_data` after a double error and the outputs of the other operation are not specified and not compared. The reset is applied only at the start of the run. The assertion pass counts were not collected. Not run on the course server.
