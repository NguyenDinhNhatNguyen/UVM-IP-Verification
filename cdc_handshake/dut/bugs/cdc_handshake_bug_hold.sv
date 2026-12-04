// BUG VARIANT 2. Data transfer between two clock domains with a toggle request and a toggle acknowledge, each through a
// two flop synchronizer. One transfer in flight at a time. See docs/spec.md.
module cdc_handshake (
  // source domain
  input  logic        src_clk,
  input  logic        src_rst_n,
  input  logic        src_valid,
  input  logic [31:0] src_data,
  output logic        src_ready,
  // destination domain
  input  logic        dst_clk,
  input  logic        dst_rst_n,
  output logic        dst_valid,
  output logic [31:0] dst_data
);

  logic        req_t, ack_t;           // toggle request (source domain), toggle acknowledge (destination domain)
  logic        busy;
  logic [31:0] data_q;                 // held by the source until the acknowledge is back
  logic        as1, as2;               // acknowledge synchronizer, source domain
  logic        rs1, rs2, rs3;          // request synchronizer (rs3: previous rs2), destination domain

  assign src_ready = !busy;

  always_ff @(posedge src_clk or negedge src_rst_n) begin
    if (!src_rst_n) begin
      req_t <= 1'b0; busy <= 1'b0; data_q <= 32'h0; as1 <= 1'b0; as2 <= 1'b0;
    end else begin
      data_q <= src_data;   // BUG: the data register is not held after the accept
      as1 <= ack_t;
      as2 <= as1;
      if (src_valid && !busy) begin
        req_t  <= ~req_t;
        busy   <= 1'b1;
      end else if (busy && as2 == req_t) busy <= 1'b0;
    end
  end

  always_ff @(posedge dst_clk or negedge dst_rst_n) begin
    if (!dst_rst_n) begin
      rs1 <= 1'b0; rs2 <= 1'b0; rs3 <= 1'b0; ack_t <= 1'b0; dst_valid <= 1'b0; dst_data <= 32'h0;
    end else begin
      rs1 <= req_t;
      rs2 <= rs1;
      rs3 <= rs2;
      dst_valid <= (rs2 != rs3);
      if (rs2 != rs3) begin
        dst_data <= data_q;
        ack_t    <= rs2;
      end
    end
  end

endmodule
