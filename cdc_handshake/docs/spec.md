# cdc_handshake specification

This block was written for this repository. The specification below was written before the testbench.

A transfer of one 32 bit word from a source clock domain to a destination clock domain. The two clocks are asynchronous. The request and the acknowledge are toggle signals, each one crossing through a two flop synchronizer. One transfer is in flight at a time: the source can accept a new word only after the previous one was delivered and acknowledged.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `src_clk` | input | 1 | Source clock |
| `src_rst_n` | input | 1 | Source reset, asynchronous, active low |
| `src_valid` | input | 1 | A word is offered. It must stay 1, with `src_data` stable, until it is accepted |
| `src_data` | input | 32 | Word to transfer |
| `src_ready` | output | 1 | The block can accept a word |
| `dst_clk` | input | 1 | Destination clock |
| `dst_rst_n` | input | 1 | Destination reset, asynchronous, active low. It must be asserted and released together with `src_rst_n` |
| `dst_valid` | output | 1 | `dst_data` is a delivered word, for one destination clock |
| `dst_data` | output | 32 | Delivered word |

A word is accepted at a rising edge of `src_clk` where `src_valid` and `src_ready` are both 1 (the values before the edge).

## Behavior

| Rule | Description |
|---|---|
| C1 | After the reset `src_ready` is 1 and `dst_valid` is 0 |
| C2 | `src_ready` is 0 at the clock after an accepted word. A word is never accepted before the previous one has reached the destination (its `dst_valid` is set at the 3rd destination edge after its accept, one edge before it can be seen) |
| C3 | Every accepted word is delivered once: one `dst_valid` pulse of one destination clock per accepted word, with `dst_data` equal to the accepted `src_data`. Words are delivered in the order they were accepted, none is lost and none is repeated. `dst_valid` is never 1 without an accepted word |
| C4 | `dst_valid` is 1 at the 4th rising edge of `dst_clk` after the accept edge (the values before that edge), for any ratio of the two clock periods, when no edge of the two clocks happens at the same time |
| C5 | After the delivery, `src_ready` goes back to 1. The testbench allows 2000 ns for it |
| C6 | `src_data` can change in the clock after the accept: the delivered word is not affected |

The block does not model metastability: the synchronizers add the delay of two destination (or source) clock edges. The testbench never makes the two clock edges coincide.
