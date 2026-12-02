// Serializing mux, see docs/spec.md. Module name and ports follow the course mux testbench.
module dut (
  input  logic        in_req,
  input  logic [1:0]  in_chan,
  input  logic [31:0] in_data,
  input  logic        rst,
  input  logic        clk,
  output logic        q_full,
  output logic [1:0]  out_chan,
  output logic [7:0]  out_data0,
  output logic [7:0]  out_data1,
  output logic [7:0]  out_data2,
  output logic [7:0]  out_data3,
  output logic        valid
);

  localparam int DEPTH = 6;

  logic [33:0] mem [0:DEPTH-1];   // {chan, data}
  logic [2:0]  wptr, rptr, cnt;   // cnt counts outstanding words
  logic [1:0]  beat;

  wire        push = in_req && !q_full;
  wire        last = valid && (beat == 2'd3);
  wire [33:0] head = mem[rptr];
  wire [7:0]  cur  = head[31 - 8*beat -: 8];      // most significant byte first

  assign q_full = (cnt == DEPTH-1);                // BUG: full at 5 outstanding words

  always_comb begin
    out_chan  = 2'd0;
    out_data0 = 8'h00;
    out_data1 = 8'h00;
    out_data2 = 8'h00;
    out_data3 = 8'h00;
    if (valid) begin
      out_chan = head[33:32];
      case (head[33:32])
        2'd0: out_data0 = cur;
        2'd1: out_data1 = cur;
        2'd2: out_data2 = cur;
        2'd3: out_data3 = cur;
      endcase
    end
  end

  always_ff @(posedge clk) begin
    if (rst) begin
      wptr  <= '0;
      rptr  <= '0;
      cnt   <= '0;
      beat  <= '0;
      valid <= 1'b0;
    end else begin
      if (push) begin
        mem[wptr] <= {in_chan, in_data};
        wptr      <= (wptr == DEPTH-1) ? 3'd0 : wptr + 3'd1;
      end
      if (last) rptr <= (rptr == DEPTH-1) ? 3'd0 : rptr + 3'd1;
      cnt <= cnt + push - last;
      if (!valid) begin
        if (cnt != 0) begin
          valid <= 1'b1;
          beat  <= 2'd0;
        end
      end else begin
        beat <= beat + 2'd1;
        if (last) valid <= (cnt > 1) || push;    // another word is already queued or arrives now
      end
    end
  end

endmodule
