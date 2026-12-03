// 8 bit ALU, 2 stage pipeline. See docs/spec.md.
module alu (
  input  logic       clk,
  input  logic       rst,         // synchronous, active high
  input  logic       in_valid,
  input  logic [7:0] a,
  input  logic [7:0] b,
  input  logic [2:0] op,
  output logic       out_valid,
  output logic [7:0] result,
  output logic       zero,
  output logic       carry,
  output logic       ovf
);

  // stage 1: input registers
  logic       v1;
  logic [7:0] a_r, b_r;
  logic [2:0] op_r;

  always_ff @(posedge clk) begin
    if (rst) v1 <= 1'b0;
    else     v1 <= in_valid;
    a_r  <= a;
    b_r  <= b;
    op_r <= op;
  end

  // stage 2: compute and register
  logic [7:0] r;
  logic       c, v;
  logic [8:0] sum, diff;
  logic [2:0] s;

  always_comb begin
    sum  = {1'b0, a_r} + {1'b0, b_r};
    diff = {1'b0, a_r} - {1'b0, b_r};
    s    = b_r[2:0];
    r = 8'h00; c = 1'b0; v = 1'b0;
    case (op_r)
      3'd0: begin r = sum[7:0];  c = a_r[7] & b_r[7];  v =  /* BUG: wrong carry */ (a_r[7] == b_r[7]) && (r[7] != a_r[7]); end
      3'd1: begin r = diff[7:0]; c = diff[8]; v = (a_r[7] != b_r[7]) && (r[7] != a_r[7]); end
      3'd2: r = a_r & b_r;
      3'd3: r = a_r | b_r;
      3'd4: r = a_r ^ b_r;
      3'd5: begin r = a_r << s; c = (s == 0) ? 1'b0 : a_r[8 - s]; end
      3'd6: begin r = a_r >> s; c = (s == 0) ? 1'b0 : a_r[s - 1]; end
      3'd7: r = ($signed(a_r) < $signed(b_r)) ? 8'h01 : 8'h00;
    endcase
  end

  always_ff @(posedge clk) begin
    if (rst) out_valid <= 1'b0;
    else     out_valid <= v1;
    if (v1) begin
      result <= r;
      zero   <= (r == 8'h00);
      carry  <= c;
      ovf    <= v;
    end
  end

endmodule
