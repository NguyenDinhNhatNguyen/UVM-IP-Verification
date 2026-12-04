// BUG VARIANT 2. AHB-Lite slave to APB master bridge, single transfers (every beat of a burst is a separate APB transfer),
// wait states from PREADY, two cycle ERROR response from PSLVERR. See docs/spec.md.
module ahb2apb (
  input  logic        HCLK,
  input  logic        HRESETn,
  // AHB-Lite slave
  input  logic        HSEL,
  input  logic [7:0]  HADDR,
  input  logic [1:0]  HTRANS,
  input  logic        HWRITE,
  input  logic [31:0] HWDATA,
  input  logic        HREADY,        // HREADY of the bus (the previous transfer is complete)
  output logic [31:0] HRDATA,
  output logic        HREADYOUT,
  output logic        HRESP,         // 0 OKAY, 1 ERROR
  // APB master
  output logic [7:0]  PADDR,
  output logic        PSEL,
  output logic        PENABLE,
  output logic        PWRITE,
  output logic [31:0] PWDATA,
  input  logic [31:0] PRDATA,
  input  logic        PREADY,
  input  logic        PSLVERR
);

  typedef enum logic [2:0] {S_IDLE, S_SETUP, S_ACCESS, S_ERR1, S_ERR2} state_t;
  state_t      st;
  logic [7:0]  addr_q;
  logic        wr_q, hready_q, hresp_q;
  logic [31:0] wdata_q, rdata_q;

  assign HREADYOUT = hready_q;
  assign HRESP     = hresp_q;
  assign HRDATA    = rdata_q;
  assign PSEL      = (st == S_SETUP) || (st == S_ACCESS);
  assign PENABLE   = (st == S_ACCESS);
  assign PADDR     = addr_q;
  assign PWRITE    = wr_q;
  assign PWDATA    = (st == S_SETUP) ? HWDATA : wdata_q;   // HWDATA is the data phase of the accepted address

  always_ff @(posedge HCLK or negedge HRESETn) begin
    if (!HRESETn) begin
      st <= S_IDLE; addr_q <= 8'h0; wr_q <= 1'b0; hready_q <= 1'b1; hresp_q <= 1'b0; wdata_q <= 32'h0; rdata_q <= 32'h0;
    end else begin
      case (st)
        S_IDLE: if (HSEL && HTRANS[1] && HREADY) begin
          addr_q   <= HADDR;
          wr_q     <= HWRITE;
          hready_q <= 1'b0;
          st       <= S_SETUP;
        end
        S_SETUP: begin
          wdata_q <= HWDATA;
          st      <= S_ACCESS;
        end
        S_ACCESS: if (PREADY) begin
          rdata_q <= PRDATA;
          if (PSLVERR) begin
            hresp_q  <= 1'b1;           // BUG: HREADYOUT goes to 1 at once, the ERROR response lasts one clock
            hready_q <= 1'b1;
            st       <= S_ERR2;
          end else begin
            hready_q <= 1'b1;
            st       <= S_IDLE;
          end
        end
        S_ERR1: begin
          hready_q <= 1'b1;             // second cycle of the ERROR response
          st       <= S_ERR2;
        end
        S_ERR2: begin
          hresp_q <= 1'b0;
          st      <= S_IDLE;
        end
        default: st <= S_IDLE;
      endcase
    end
  end

endmodule
