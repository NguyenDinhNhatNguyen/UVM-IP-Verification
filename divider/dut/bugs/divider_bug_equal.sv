// BUG 1: the subtract test uses ">" so a partial remainder equal to the divisor is not subtracted.
module divider (
  input  logic        clk,
  input  logic        rst,        // synchronous, active high
  input  logic        start,
  input  logic [15:0] dividend,
  input  logic [15:0] divisor,
  output logic        busy,
  output logic        done,
  output logic [15:0] quotient,
  output logic [15:0] remainder,
  output logic        div0
);

  logic [15:0] dvs;
  logic [4:0]  cnt;
  logic [15:0] t;

  assign t = {remainder[14:0], quotient[15]};

  always_ff @(posedge clk) begin
    if (rst) begin
      busy <= 1'b0; done <= 1'b0; div0 <= 1'b0;
      quotient <= 16'h0000; remainder <= 16'h0000; dvs <= 16'h0000; cnt <= 5'd0;
    end else begin
      done <= 1'b0;
      if (!busy) begin
        if (start) begin
          if (divisor == 16'h0000) begin
            quotient <= 16'hFFFF; remainder <= dividend; div0 <= 1'b1; done <= 1'b1;
          end else begin
            busy <= 1'b1; cnt <= 5'd15; remainder <= 16'h0000; quotient <= dividend; dvs <= divisor; div0 <= 1'b0;
          end
        end
      end else begin
        if (t > dvs) begin remainder <= t - dvs; quotient <= {quotient[14:0], 1'b1}; end
        else          begin remainder <= t;       quotient <= {quotient[14:0], 1'b0}; end
        cnt <= cnt - 5'd1;
        if (cnt == 5'd0) begin busy <= 1'b0; done <= 1'b1; end
      end
    end
  end

endmodule
