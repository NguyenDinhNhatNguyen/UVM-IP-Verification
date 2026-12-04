// BUG 2: a write to an unmapped address (or to the read only register) answers OKAY.
module axil_regfile (
  input  logic        clk,
  input  logic        rst,          // synchronous, active high
  // write address
  input  logic [7:0]  awaddr,
  input  logic        awvalid,
  output logic        awready,
  // write data
  input  logic [31:0] wdata,
  input  logic [3:0]  wstrb,
  input  logic        wvalid,
  output logic        wready,
  // write response
  output logic [1:0]  bresp,
  output logic        bvalid,
  input  logic        bready,
  // read address
  input  logic [7:0]  araddr,
  input  logic        arvalid,
  output logic        arready,
  // read data
  output logic [31:0] rdata,
  output logic [1:0]  rresp,
  output logic        rvalid,
  input  logic        rready
);

  localparam logic [1:0] OKAY = 2'b00, SLVERR = 2'b10;
  localparam logic [31:0] ID = 32'h1234_5678;       // register 3, read only

  logic [31:0] reg0, reg1, reg2;
  logic        aw_got, w_got;
  logic [7:0]  aw_q;
  logic [31:0] w_q;
  logic [3:0]  s_q;

  assign awready = !aw_got && !bvalid;
  assign wready  = !w_got  && !bvalid;
  assign arready = !rvalid;

  function automatic logic [31:0] merge(logic [31:0] old, logic [31:0] d, logic [3:0] s);
    logic [31:0] r;
    r = old;
    for (int i = 0; i < 4; i++) if (s[i]) r[8*i +: 8] = d[8*i +: 8];
    return r;
  endfunction

  wire        aw_ok  = (aw_q[7:4] == 4'h0);
  wire [1:0]  aw_idx = aw_q[3:2];
  wire        ar_ok  = (araddr[7:4] == 4'h0);

  always_ff @(posedge clk) begin
    if (rst) begin
      reg0 <= 32'h0; reg1 <= 32'h0; reg2 <= 32'h0;
      aw_got <= 1'b0; w_got <= 1'b0; bvalid <= 1'b0; bresp <= OKAY; rvalid <= 1'b0; rresp <= OKAY; rdata <= 32'h0;
      aw_q <= 8'h0; w_q <= 32'h0; s_q <= 4'h0;
    end else begin
      if (awvalid && awready) begin aw_got <= 1'b1; aw_q <= awaddr; end
      if (wvalid  && wready)  begin w_got  <= 1'b1; w_q  <= wdata; s_q <= wstrb; end

      if (aw_got && w_got && !bvalid) begin
        aw_got <= 1'b0; w_got <= 1'b0; bvalid <= 1'b1;
        if (aw_ok && aw_idx != 2'd3) begin
          bresp <= OKAY;
          case (aw_idx)
            2'd0: reg0 <= merge(reg0, w_q, s_q);
            2'd1: reg1 <= merge(reg1, w_q, s_q);
            2'd2: reg2 <= merge(reg2, w_q, s_q);
            default: ;
          endcase
        end else bresp <= OKAY;
      end
      if (bvalid && bready) bvalid <= 1'b0;

      if (arvalid && arready) begin
        rvalid <= 1'b1;
        if (ar_ok) begin
          rresp <= OKAY;
          case (araddr[3:2])
            2'd0: rdata <= reg0;
            2'd1: rdata <= reg1;
            2'd2: rdata <= reg2;
            default: rdata <= ID;
          endcase
        end else begin rresp <= SLVERR; rdata <= 32'h0; end
      end
      if (rvalid && rready) rvalid <= 1'b0;
    end
  end

endmodule
