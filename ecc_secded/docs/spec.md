# ecc_secded specification

This block was written for this repository. The specification below was written before the testbench.

A single error correcting, double error detecting (SECDED) code for 32 bit data: an extended Hamming code with a 39 bit codeword. One operation, encode or decode, can be accepted every clock. The result is registered, so it appears one clock later.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `in_valid` | input | 1 | The operands of this clock are an operation |
| `op` | input | 1 | 0 = encode, 1 = decode |
| `data` | input | 32 | Data to encode (used when `op` = 0) |
| `code` | input | 39 | Codeword to decode (used when `op` = 1) |
| `out_valid` | output | 1 | The outputs of the operation of the previous clock are valid |
| `out_code` | output | 39 | Codeword (valid after an encode) |
| `out_data` | output | 32 | Corrected data (valid after a decode) |
| `sec` | output | 1 | A single bit error was found and corrected (valid after a decode) |
| `ded` | output | 1 | A double bit error was detected, not corrected (valid after a decode) |
| `pos` | output | 6 | Index in `code` of the corrected bit, 0 when `sec` = 0 (valid after a decode) |

## Codeword layout

`code[0]` is the overall parity bit. `code[1]` to `code[38]` are the Hamming positions 1 to 38. The positions 1, 2, 4, 8, 16 and 32 are check bits. The other 32 positions, in increasing order, hold `data[0]` to `data[31]`: `data[0]` is at position 3, `data[1]` at 5, `data[2]` at 6, `data[3]` at 7, `data[4]` to `data[10]` at 9 to 15, `data[11]` to `data[25]` at 17 to 31, `data[26]` to `data[31]` at 33 to 38.

Check bit at position 2^j is the XOR of all the other bits whose position has bit j set, so that the XOR of every position with bit j set is 0. `code[0]` is the XOR of `code[38:1]`, so that the XOR of all 39 bits is 0 (even parity).

## Behavior

| Rule | Description |
|---|---|
| E1 | After a reset `out_valid` is 0 |
| E2 | `out_valid` is `in_valid` delayed by one clock. An operation with `in_valid` = 0 produces nothing |
| E3 | Encode: `out_code` is the codeword of `data` as defined above |
| E4 | Decode of a codeword without error: `out_data` is the 32 data bits, `sec` = 0, `ded` = 0, `pos` = 0 |
| E5 | Decode of a codeword with exactly one flipped bit (at any of the 39 indexes, check bits and `code[0]` included): `out_data` is the original data, `sec` = 1, `ded` = 0, `pos` is the index of the flipped bit |
| E6 | Decode of a codeword with exactly two flipped bits: `ded` = 1, `sec` = 0, `pos` = 0. `out_data` is not specified |
| E7 | The syndrome is the XOR of the positions of the bits that are 1 in `code[38:1]`. With an odd parity of all 39 bits and a syndrome above 38 the error cannot be a single one: `ded` = 1, `sec` = 0 |

Three or more flipped bits are not specified and are not tested. The value of the outputs that belong to the other operation (`out_code` after a decode, the decode outputs after an encode) is not specified and is not checked.
