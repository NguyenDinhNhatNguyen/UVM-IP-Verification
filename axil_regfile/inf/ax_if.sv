//***************************************************************************************************************
// Interface of axil_regfile with AXI4-Lite handshake assertions (rules A1 to A3 of docs/spec.md)
//***************************************************************************************************************
`timescale 1ns/1ps

interface ax_if (input logic clk, input logic rst);

  // master side, driven by the testbench
  logic [7:0]  awaddr, araddr;
  logic        awvalid, wvalid, bready, arvalid, rready;
  logic [31:0] wdata;
  logic [3:0]  wstrb;
  // slave side, driven by the DUT
  wire         awready, wready, bvalid, arready, rvalid;
  wire  [1:0]  bresp, rresp;
  wire  [31:0] rdata;

  initial begin
    awaddr = 0; araddr = 0; awvalid = 0; wvalid = 0; bready = 0; arvalid = 0; rready = 0; wdata = 0; wstrb = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst0, seen_rst;
  always @(posedge clk) begin
    if (rst === 1'b1) seen_rst0 <= 1'b1;
    if (seen_rst0)    seen_rst  <= 1'b1;
  end

  // master rules (checked on the stimulus): a valid stays up, with a stable payload, until the ready
  A_M_AW: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (awvalid && !awready) |=> (awvalid && $stable(awaddr)))
    else $error("A_M_AW: master dropped awvalid or changed awaddr before awready");
  A_M_W: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (wvalid && !wready) |=> (wvalid && $stable(wdata) && $stable(wstrb)))
    else $error("A_M_W: master dropped wvalid or changed wdata or wstrb before wready");
  A_M_AR: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (arvalid && !arready) |=> (arvalid && $stable(araddr)))
    else $error("A_M_AR: master dropped arvalid or changed araddr before arready");

  // slave rules (checked on the DUT)
  A_S_B: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (bvalid && !bready) |=> (bvalid && $stable(bresp)))
    else $error("A_S_B: bvalid dropped or bresp changed before bready");
  A_S_R: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (rvalid && !rready) |=> (rvalid && $stable(rdata) && $stable(rresp)))
    else $error("A_S_R: rvalid dropped or rdata or rresp changed before rready");
  A_S_KNOWN: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    !$isunknown({awready, wready, bvalid, arready, rvalid}))
    else $error("A_S_KNOWN: a ready or valid output is X or Z");
  A_S_RESP_KNOWN: assert property (@(posedge clk) disable iff (!seen_rst || rst)
    (bvalid |-> !$isunknown(bresp)) and (rvalid |-> !$isunknown({rdata, rresp})))
    else $error("A_S_RESP_KNOWN: a response is X while valid");

  C_B_WAIT: cover property (@(posedge clk) bvalid && !bready);
  C_R_WAIT: cover property (@(posedge clk) rvalid && !rready);

endinterface
