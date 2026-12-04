# apb2wb test plan

The rules W1 to W7 are in [spec.md](spec.md). One test, `br_demo_test`, runs a directed part and then random accesses. The testbench is the APB master and also a Wishbone slave: a 16 word memory at 0x00 to 0x3F, a planned `ack` delay (1 to 15 clocks, or 16 and more to force a timeout) and an optional `err`. Addresses from 0x40 answer with `err`.

## Checks

| Check | Where | Rules |
|---|---|---|
| The Wishbone request follows the access phase and carries the payload of the APB transfer | SVA `A_WB_REQ`, `A_WB_PAYLOAD`, scoreboard per clock | W1, W2 |
| `PREADY` only in the access phase, `PSLVERR` only together with `PREADY` | SVA `A_PREADY_ONLY_ACCESS`, `A_PSLVERR_WITH_READY` | W3, W5 |
| Access clock of `PREADY` and the error flag of every transfer equal the plan (delay 1 to 15 ends at clock 0 to 14, a delay of 16 or more ends at clock 15 with `PSLVERR`) | scoreboard, `ACCESS` lines | W3, W4, W5 |
| Read data equals the memory model, which is updated only by writes that ended without error | scoreboard, `READ` lines | W6 |

## Directed scenarios

| Id | Scenario | Rules |
|---|---|---|
| W1 | Write and read back every word | W1, W2, W6 |
| W2 | Every delay from 1 to 15, write and read | W3 |
| W3 | Timeouts of a write and a read (delay 16 and more), the write must not change the memory | W4, W5 |
| W4 | Slave error and unmapped addresses, write and read | W5 |
| W5 | Strobes: each lane, none, partial | W2 |
| W6 | A timeout followed at once by normal accesses | W7 |
| W7 | Random accesses (reads, writes, delays, errors, addresses) | all |

## Coverage

| Group | Content |
|---|---|
| `cg_acc` | operation (read, write) crossed with delay class (1, 2 to 4, 5 to 14, 15, timeout) |
| `cg_err` | result kind (ok, slave error, unmapped, timeout) crossed with operation |
| `cg_sel` | strobe class (all, none, partial) |

## Bug injection

| BUG | File | Change | Expected to be caught by |
|---|---|---|---|
| 1 | `apb2wb_bug_rdata.sv` | read data is taken at the first access clock, not at `PREADY` | `READ` check after W2 |
| 2 | `apb2wb_bug_timeout.sv` | `PSLVERR` is not set on the timeout | `ACCESS` check after W3 |

## Pass criteria

Normal run: `UVM_ERROR` 0, simulator errors (assertion failures) 0, coverage 100 percent. Bug runs: `UVM_ERROR` above 0.
