# crc8 specification

This block was written for this repository. The specification below was written before the testbench.

A byte-wise CRC-8 generator: polynomial x^8 + x^2 + x + 1 (0x07), initial value 0x00, input and output not reflected, no final XOR. This is the algorithm called CRC-8 in the CRC catalogue. Its check value for the ASCII string "123456789" is 0xF4.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `start` | input | 1 | Start of a new message: the CRC register is cleared |
| `in_valid` | input | 1 | `in_data` is a byte of the message |
| `in_data` | input | 8 | Message byte |
| `crc` | output | 8 | CRC register |
| `crc_valid` | output | 1 | The CRC register was updated by a byte in the previous clock |

## Behavior

| Rule | Description |
|---|---|
| C1 | After reset `crc = 0x00` and `crc_valid = 0` |
| C2 | `start = 1` with `in_valid = 0` at a clock edge clears `crc` to 0x00 |
| C3 | `in_valid = 1` at a clock edge updates `crc` with the byte. When `start = 1` in the same clock, the update begins from 0x00 instead of the old `crc` |
| C4 | The update of a byte is: `crc = crc ^ byte`, then 8 times: shift left by one and, if the bit shifted out was 1, XOR with 0x07 |
| C5 | With `start = 0` and `in_valid = 0`, `crc` does not change |
| C6 | `crc_valid` is `in_valid` delayed by one clock |
| C7 | After the bytes of "123456789" (0x31 to 0x39) with `start` on the first byte, `crc = 0xF4` |
