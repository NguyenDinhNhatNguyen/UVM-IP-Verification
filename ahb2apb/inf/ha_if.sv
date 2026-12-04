//***************************************************************************************************************
// Interface of ahb2apb with the assertions for rules H1, H3, H4 and H6 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface ha_if (input logic clk, input logic rst);

  // AHB-Lite master side, driven by the testbench
  logic        HSEL;
  logic [7:0]  HADDR;
  logic [1:0]  HTRANS;
  logic        HWRITE;
  logic [31:0] HWDATA;
  // AHB-Lite slave side, driven by the DUT
  wire  [31:0] HRDATA;
  wire         HREADYOUT;
  wire         HRESP;
  // single slave bus: the bus ready is the ready of the bridge
  wire         HREADY = HREADYOUT;
  // APB master side, driven by the DUT
  wire  [7:0]  PADDR;
  wire         PSEL, PENABLE, PWRITE;
  wire  [31:0] PWDATA;
  // APB slave side, driven by the testbench
  logic [31:0] PRDATA;
  logic        PREADY;
  logic        PSLVERR;

  initial begin
    HSEL = 0; HADDR = 0; HTRANS = 0; HWRITE = 0; HWDATA = 0;
    PRDATA = 0; PREADY = 0; PSLVERR = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  wire accept = HSEL && HTRANS[1] && HREADY && !HRESP;

  // H3: an accepted address phase is followed by a wait state
  A_WAIT_AFTER_ACCEPT: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(HREADYOUT))
    accept |=> !HREADYOUT)
    else $error("A_WAIT_AFTER_ACCEPT: HREADYOUT stayed 1 after an accepted address phase");

  // H3: the access phase always follows the setup phase
  A_SETUP_ACCESS: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PSEL))
    (PSEL && !PENABLE) |=> (PSEL && PENABLE))
    else $error("A_SETUP_ACCESS: no access phase after the setup phase");

  A_PENABLE_PSEL: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PSEL))
    PENABLE |-> PSEL)
    else $error("A_PENABLE_PSEL: PENABLE without PSEL");

  // H4: the payload is stable in the access phase until PREADY
  A_ACCESS_STABLE: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PSEL))
    (PSEL && PENABLE && !PREADY) |=> (PSEL && PENABLE && $stable(PADDR) && $stable(PWRITE) && (!PWRITE || $stable(PWDATA))))
    else $error("A_ACCESS_STABLE: the APB payload changed while waiting for PREADY");

  // H6: the ERROR response lasts two clocks
  A_ERR_FIRST: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(HRESP) || $isunknown(HREADYOUT))
    (HRESP && !HREADYOUT) |=> (HRESP && HREADYOUT))
    else $error("A_ERR_FIRST: the first ERROR clock is not followed by the second one");

  A_ERR_SECOND: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(HRESP) || $isunknown(HREADYOUT))
    (HRESP && HREADYOUT) |-> $past(HRESP && !HREADYOUT))
    else $error("A_ERR_SECOND: the ERROR response is a single clock");

  A_KNOWN: assert property (@(posedge clk) disable iff (rst || !seen_rst)
    !$isunknown({HREADYOUT, HRESP, PSEL, PENABLE}))
    else $error("A_KNOWN: HREADYOUT, HRESP, PSEL or PENABLE is X or Z");

  C_ERROR: cover property (@(posedge clk) HRESP && HREADYOUT);
  C_BACK_TO_BACK: cover property (@(posedge clk) accept ##1 !HREADYOUT [*1:$] ##1 accept);

endinterface
