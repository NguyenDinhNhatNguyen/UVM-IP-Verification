// Round-robin arbiter, 4 requesters, registered one-hot grant. See docs/spec.md.
module arbiter (
  input  logic       clk,
  input  logic       rst,       // synchronous, active high
  input  logic [3:0] req,
  output logic [3:0] grant
);

  logic [1:0] last;             // last requester that was granted

  logic       found;
  logic [1:0] sel;

  always_comb begin
    found = 1'b0;
    sel   = 2'd0;
    for (int k = 1; k <= 4; k++) begin
      logic [1:0] idx;
      idx = last + 2'(k);
      if (!found && req[idx]) begin
        found = 1'b1;
        sel   = idx;
      end
    end
  end

  always_ff @(posedge clk) begin
    if (rst) begin
      grant <= 4'b0000;
      last  <= 2'd3;
    end else begin
      grant <= 4'b0001;   // BUG: grant requester 0 when nobody requests
      if (found) begin
        grant[sel] <= 1'b1;
        last       <= sel;
      end
    end
  end

endmodule
