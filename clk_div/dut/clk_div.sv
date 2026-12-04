// Clock divider, ratio 2 to 255, duty 50 percent also for odd ratios. See docs/spec.md.
module clk_div (
  input  logic       clk,
  input  logic       rst,       // synchronous, active high
  input  logic       cfg_we,    // write cfg_div into the ratio register, restart the divider
  input  logic [7:0] cfg_div,
  output logic       clk_out
);

  logic [7:0] div, cnt;
  logic       pos, neg;

  wire [7:0] d  = (div < 8'd2) ? 8'd2 : div;      // effective ratio
  wire [7:0] hi = (d >> 1) + d[0];               // clocks of the high phase of pos
  wire [7:0] nx = (cnt == d - 8'd1) ? 8'd0 : cnt + 8'd1;

  always_ff @(posedge clk) begin
    if (rst) begin
      div <= 8'd2; cnt <= 8'd0; pos <= 1'b1;
    end else if (cfg_we) begin
      div <= cfg_div; cnt <= 8'd0; pos <= 1'b1;
    end else begin
      cnt <= nx;
      pos <= (nx < hi);
    end
  end

  // odd ratio: pos is delayed by half a clock and ANDed with itself, so the high time loses half a clock
  always_ff @(negedge clk) neg <= pos;

  assign clk_out = d[0] ? (pos & neg) : pos;

endmodule
