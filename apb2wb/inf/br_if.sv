//***************************************************************************************************************
// Interface of apb2wb with the assertions for rules W1 to W3 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface br_if (input logic clk, input logic rst);

  // APB, driven by the testbench
  logic [7:0]  PADDR;
  logic        PSEL, PENABLE, PWRITE;
  logic [31:0] PWDATA;
  logic [3:0]  PSTRB;
  // APB, driven by the DUT
  wire  [31:0] PRDATA;
  wire         PREADY, PSLVERR;
  // Wishbone, driven by the DUT
  wire  [7:0]  wb_adr;
  wire  [31:0] wb_dat_o;
  wire  [3:0]  wb_sel;
  wire         wb_we, wb_cyc, wb_stb;
  // Wishbone slave model: the ack and err of the model only count while stb is 1
  logic        ack_r, err_r;
  logic [31:0] wb_dat_i;
  wire         wb_ack = ack_r && wb_stb;
  wire         wb_err = err_r && wb_stb;

  initial begin
    PADDR = 0; PSEL = 0; PENABLE = 0; PWRITE = 0; PWDATA = 0; PSTRB = 4'hF;
    ack_r = 0; err_r = 0; wb_dat_i = 0;
  end

  // the DUT registers are unknown until the first reset
  bit seen_rst;
  always @(posedge clk) if (rst === 1'b1) seen_rst <= 1'b1;

  wire access = PSEL && PENABLE;

  // W1: the Wishbone request follows the APB access phase
  A_WB_REQ: assert property (@(posedge clk) disable iff (rst || !seen_rst)
    (wb_cyc == access) && (wb_stb == access))
    else $error("A_WB_REQ: wb_cyc or wb_stb is not equal to PSEL && PENABLE");

  A_WB_PAYLOAD: assert property (@(posedge clk) disable iff (rst || !seen_rst)
    access |-> (wb_adr == PADDR && wb_dat_o == PWDATA && wb_sel == PSTRB && wb_we == PWRITE))
    else $error("A_WB_PAYLOAD: Wishbone address, data, select or we differs from the APB access");

  // W2: PREADY is 0 outside the access phase
  A_PREADY_ONLY_ACCESS: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PREADY))
    PREADY |-> access)
    else $error("A_PREADY_ONLY_ACCESS: PREADY outside the access phase");

  A_PSLVERR_WITH_READY: assert property (@(posedge clk) disable iff (rst || !seen_rst || $isunknown(PSLVERR))
    PSLVERR |-> (PREADY && access))
    else $error("A_PSLVERR_WITH_READY: PSLVERR without PREADY in the access phase");

  C_WAIT: cover property (@(posedge clk) access && !PREADY);
  C_ERR:  cover property (@(posedge clk) PREADY && PSLVERR);

endinterface
