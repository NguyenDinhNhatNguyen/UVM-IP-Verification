// Debouncer for one input, N = 8 clocks, with a rising and a falling edge pulse. See docs/spec.md.
module debouncer #(parameter int N = 8) (
  input  logic clk,
  input  logic rst,      // synchronous, active high
  input  logic din,      // asynchronous source, sampled by two flops
  output logic dout,
  output logic rise,
  output logic fall
);

  logic       s1, s2;
  logic [3:0] cnt;

  always_ff @(posedge clk) begin
    if (rst) begin
      s1 <= 1'b0; s2 <= 1'b0; dout <= 1'b0; cnt <= 4'd0; rise <= 1'b0; fall <= 1'b0;
    end else begin
      s1 <= din; s2 <= s1;
      rise <= 1'b0; fall <= 1'b0;
      if (s2 == dout)          cnt <= 4'd0;
      else if (cnt == N - 1) begin
        dout <= s2; cnt <= 4'd0; rise <= s2; fall <= ~s2;
      end
      else                     cnt <= cnt + 4'd1;
    end
  end

endmodule
