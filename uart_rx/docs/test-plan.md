# uart_rx test plan

Two verification items: the received byte matches the byte sent, and `o_data` is stable.

## Item 1: rx_data matches o_data

| ID | Check | Stimulus | Checker | Coverage |
|---|---|---|---|---|
| 1.1 | Random bytes are received | 20 random bytes | `uart_sb` compare | `rx_data.cp_data` ranges |
| 1.2 | Corner bytes | 00, FF, 55, AA, 01, 80 first | `uart_sb` compare | `cp_data` corner bins |
| 1.3 | LSB first | 01 and 80 plus random | `uart_sb` compare | `cp_bit0..7`, each 0 and 1 |
| 1.4 | Back-to-back frames | `idle_bits = 0` | `uart_sb` compare | `cp_gap` zero |
| 1.5 | Idle gaps 1 to 10 bit times | `idle_bits` in 1..10 | `uart_sb` compare | `cp_gap` short, long |
| 1.6 | No lost or extra frames | all tests | `uart_sb` fifo empty at end, error on actual with empty ref | none |
| 1.7 | Stop bit is 1 when `o_valid` is high | all frames | `uart_slave_monitor` | none |

## Item 2: o_data stable

| ID | Check | Checker | Coverage |
|---|---|---|---|
| 2.1 | `o_data` stable when `o_valid` rises | SVA `A_DATA_STABLE_VALID` | `C_VALID` |
| 2.2 | `o_data` holds until the next start bit | SVA `A_DATA_HOLD` | `C_HOLD` |
| 2.3 | `o_valid` is a one-clock pulse | SVA `A_VALID_PULSE` | `C_VALID` |
| 2.4 | No X or Z on `o_data` when valid | SVA `A_DATA_KNOWN` | `C_VALID` |
| 2.5 | False start bit shorter than half a bit is ignored | `uart_slave_monitor` glitch check, `uart_sb` | `cg_err.cp_glitch_len` short 10..20, long 21..40 |

## Error injection (`uart_err_test`)

Every 4th random byte is sent with flipped bits (`err_mask` is not zero) while the reference keeps the original byte. The scoreboard must report `Expected MISMATCH` for it and `UVM_ERROR` only when an injected error is not detected.
