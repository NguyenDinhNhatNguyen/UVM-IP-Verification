// 32 bit barrel shifter with 4 modes and one pipeline register. See docs/spec.md.
module barrel_shifter (
  input  logic        clk,
  input  logic        rst,         // synchronous, active high
  input  logic        in_valid,
  input  logic [31:0] data,
  input  logic [4:0]  amt,
  input  logic [1:0]  mode,
  output logic        out_valid,
  output logic [31:0] result,
  output logic        zero
);

  // five stages, stage k shifts by 2**k when amt[k] is set
  logic [31:0] x;
  int          n;

  always_comb begin
    x = data;
    for (int k = 0; k < 5; k++) begin
      n = 1 << k;
      if (amt[k]) begin
        case (mode)
          2'd0: x = x << n;
          2'd1: x = x >> n;
          2'd2: x = x >> n;                       // BUG 2: logical shift, no sign fill
          2'd3: x = (x << n) | (x >> (32 - n));
        endcase
      end
    end
  end

  always_ff @(posedge clk) begin
    if (rst) out_valid <= 1'b0;
    else     out_valid <= in_valid;
    if (in_valid) begin
      result <= x;
      zero   <= (x == 32'h0);
    end
  end

endmodule
