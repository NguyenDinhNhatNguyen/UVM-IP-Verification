// 16 bit Fibonacci LFSR with a tap mask input. See docs/spec.md.
module lfsr (
  input  logic        clk,
  input  logic        rst,      // synchronous, active high
  input  logic        load,
  input  logic [15:0] seed,
  input  logic        en,
  input  logic [15:0] taps,
  output logic [15:0] q
);

  always_ff @(posedge clk) begin
    if (rst)
      q <= 16'h0001;
    else if (en)       // BUG 2: en has priority over load
      q <= {q[14:0], ^(q & taps)};
    else if (load)
      q <= (seed == 16'h0000) ? 16'h0001 : seed;
  end

endmodule
