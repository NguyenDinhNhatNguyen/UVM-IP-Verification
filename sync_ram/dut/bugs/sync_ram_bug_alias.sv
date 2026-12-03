// Simple dual-port synchronous RAM, 32 x 8, read first. See docs/spec.md.
module sync_ram (
  input  logic       clk,
  input  logic       wr_en,
  input  logic [4:0] wr_addr,
  input  logic [7:0] wr_data,
  input  logic       rd_en,
  input  logic [4:0] rd_addr,
  output logic [7:0] rd_data,
  output logic       rd_valid
);

  logic [7:0] mem [0:31];

  always_ff @(posedge clk) begin
    if (wr_en) mem[{1'b0, wr_addr[3:0]}] <= wr_data;   // BUG: write address bit 4 ignored
    rd_valid <= rd_en;
    if (rd_en) rd_data <= mem[rd_addr];   // reads the content before this edge, so a same-address write is not seen
  end

endmodule
