// BUG 1: the read data is captured at the first clock of the access, not at the ack: wrong when there are wait states.
module apb2wb (
  input  logic        PCLK,
  input  logic        PRESETn,
  input  logic [7:0]  PADDR,
  input  logic        PSEL,
  input  logic        PENABLE,
  input  logic        PWRITE,
  input  logic [31:0] PWDATA,
  input  logic [3:0]  PSTRB,
  output logic [31:0] PRDATA,
  output logic        PREADY,
  output logic        PSLVERR,
  // Wishbone master
  output logic [7:0]  wb_adr,
  output logic [31:0] wb_dat_o,
  output logic [3:0]  wb_sel,
  output logic        wb_we,
  output logic        wb_cyc,
  output logic        wb_stb,
  input  logic [31:0] wb_dat_i,
  input  logic        wb_ack,
  input  logic        wb_err
);

  logic [31:0] rd_q;                                  // BUG: read data taken at the first clock of the access
  logic [3:0] wcnt;                                   // clocks of the access phase so far
  wire        acc = PSEL && PENABLE;
  wire        to  = acc && (wcnt == 4'd15) && !wb_ack && !wb_err;

  assign wb_adr   = PADDR;
  assign wb_dat_o = PWDATA;
  assign wb_sel   = PSTRB;
  assign wb_we    = PWRITE;
  assign wb_cyc   = acc;
  assign wb_stb   = acc;

  assign PREADY   = acc && (wb_ack || wb_err || to);
  assign PSLVERR  = acc && (wb_err || to);
  assign PRDATA   = rd_q;

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (acc && wcnt == 4'd0) rd_q <= wb_dat_i;
    if (!PRESETn)  wcnt <= 4'd0;
    else if (!acc) wcnt <= 4'd0;
    else           wcnt <= wcnt + 4'd1;
  end

endmodule
