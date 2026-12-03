# arbiter specification

This block was written for this repository. The specification below was written before the testbench.

A round-robin arbiter for 4 requesters with a registered, one-hot grant.

## Ports

| Name | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock, all logic on the rising edge |
| `rst` | input | 1 | Synchronous reset, active high |
| `req` | input | 4 | Request of each requester |
| `grant` | output | 4 | Grant, one-hot or all zero. Registered |

## Behavior

| Rule | Description |
|---|---|
| A1 | After reset `grant = 0` and requester 3 counts as the last one granted, so requester 0 has the highest priority |
| A2 | At each clock edge, if at least one bit of `req` is 1, one requester is chosen and `grant` of the next clock holds only its bit. If `req = 0`, the next `grant` is 0 |
| A3 | The chosen requester is the first one with `req = 1` when searching in the order last+1, last+2, last+3, last (wrapping from 3 to 0) |
| A4 | After a grant, the chosen requester becomes the last one granted |
| A5 | `grant` is never more than one-hot |
| A6 | A bit of `grant` is 1 only when the same bit of `req` was 1 at the clock edge that made the decision |
| A7 | A requester that keeps `req` high is granted within 4 clocks, counted from the first clock `req` is 1 |

A request is not held: `req` is sampled every clock edge and the decision does not depend on earlier requests, except through the last granted requester.
