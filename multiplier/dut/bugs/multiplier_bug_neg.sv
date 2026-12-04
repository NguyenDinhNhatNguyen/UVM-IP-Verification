// BUG 1: two negative operands are multiplied as unsigned numbers.
module multiplier (
  input  logic               clk,
  input  logic               rst,        // synchronous, active high
  input  logic               in_valid,
  input  logic signed [15:0] a,
  input  logic signed [15:0] b,
  output logic               out_valid,
  output logic signed [31:0] p
);

  logic               v1, v2;
  logic signed [15:0] ra, rb;
  logic signed [31:0] prod;

  always_ff @(posedge clk) begin
    if (rst) begin
      v1 <= 1'b0; v2 <= 1'b0; out_valid <= 1'b0;
    end else begin
      v1 <= in_valid; v2 <= v1; out_valid <= v2;
    end
    if (in_valid) begin ra <= a; rb <= b; end     // stage 1: operands
    if (v1)       prod <= (ra[15] & rb[15]) ? 32'(unsigned'(ra)) * 32'(unsigned'(rb)) : ra * rb;                // stage 2: product
    if (v2)       p    <= prod;                   // stage 3: output
  end

endmodule
