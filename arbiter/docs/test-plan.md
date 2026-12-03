# arbiter test plan

Rule IDs refer to [spec.md](spec.md).

| ID | Rule | Check | Stimulus | Checker | Coverage |
|---|---|---|---|---|---|
| R1 | A1 | State after reset and first grant | `req = 1111` right after reset | `ar_sb` | `cp_grant` |
| R2 | A2 | One grant per clock when requested, none otherwise | single requesters, idle gaps | `ar_sb` | `cp_nreq` |
| R3 | A3, A4 | Rotation order | all four requesting for 20 clocks, then pairs and triples | `ar_sb` queue of expected grants | `cx_nreq_grant` |
| R4 | A5 | Never more than one grant | all tests | SVA `A_GRANT_ONEHOT0` | none |
| R5 | A6 | No grant without a request | requests that drop after one clock | SVA `A_GRANT_NEEDS_REQ`, `ar_sb` | none |
| R6 | A7 | No starvation | requester 0 or 3 holds `req` while the others change | `ar_sb` wait counter | none |
| R7 | A2 to A4 | Random request patterns | random `req` each clock with random density | all | `cp_nreq`, `cp_grant` |

Bug injection:

| File | Bug | Expected failure |
|---|---|---|
| `dut/bugs/arbiter_bug_fixed.sv` | fixed priority (lowest index first) | R3, R6 |
| `dut/bugs/arbiter_bug_nogate.sv` | grant requester 0 when nobody requests | R2, R5 |
