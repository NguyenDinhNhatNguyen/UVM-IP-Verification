//***************************************************************************************************************
// Interface of the arbiter with assertions for rules A5 and A6 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface arb_if (input logic clk, input logic rst);

  logic [3:0] req;     // driven by the testbench
  wire  [3:0] grant;   // driven by the DUT

  initial req = 0;

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  A_GRANT_ONEHOT0: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(grant))
    $onehot0(grant))
    else $error("A_GRANT_ONEHOT0: more than one grant bit is set");

  A_GRANT_NEEDS_REQ: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(grant))
    (grant & ~$past(req)) == 4'b0000)
    else $error("A_GRANT_NEEDS_REQ: a grant bit is set for a requester that did not request");

  A_NO_REQ_NO_GRANT: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(grant))
    ($past(req) == 4'b0000) |-> (grant == 4'b0000))
    else $error("A_NO_REQ_NO_GRANT: grant is not 0 although nobody requested");

  C_GRANT: cover property (@(posedge clk) grant != 4'b0000);

endinterface
