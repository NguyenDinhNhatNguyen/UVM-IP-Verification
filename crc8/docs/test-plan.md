# crc8 test plan

Rule IDs refer to [spec.md](spec.md).

| ID | Rule | Check | Stimulus | Checker | Coverage |
|---|---|---|---|---|---|
| K1 | C1 | State after reset | reset at start | `cr_sb` | none |
| K2 | C7 | Standard vector, independent of the model | "123456789" with `start` on the first byte | `cr_sb` standard vector check (`crc` must be 0xF4) | none |
| K3 | C3, C4 | CRC of random messages | messages of 1 to 16 random bytes | `cr_sb` bitwise reference model | `cp_data`, `cp_len` |
| K4 | C4 | Data corners | bytes 00, FF, 55, AA, 01, 80 | `cr_sb` | `cp_data` |
| K5 | C3 | `start` together with the first byte | every message | `cr_sb`, SVA `A_START_CLEAR` is for K6 | `cp_start` with byte |
| K6 | C2 | `start` alone clears `crc` | start pulses between messages | `cr_sb`, SVA `A_START_CLEAR` | `cp_start` alone |
| K7 | C5 | `crc` holds while idle | gaps inside a message and between messages | `cr_sb`, SVA `A_HOLD` | `cp_gap` |
| K8 | C6 | `crc_valid` timing | all | SVA `A_VALID_DELAY` | none |
| K9 | C3 | Messages that continue after a gap | gaps of 0 to 4 clocks between bytes | `cr_sb` | `cp_gap` |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/crc8_bug_poly.sv` | polynomial 0x31 instead of 0x07 | K2, K3 |
| `dut/bugs/crc8_bug_start.sv` | `start` together with a byte does not clear the CRC | K3, K5 |
