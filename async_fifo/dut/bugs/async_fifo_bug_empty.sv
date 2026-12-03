// Asynchronous FIFO with Gray coded pointers and 2 flip-flop synchronizers. See docs/spec.md.
module async_fifo #(
  parameter DATA_W = 8,
  parameter ADDR_W = 4
) (
  // write domain
  input  logic              wr_clk,
  input  logic              wr_rst_n,
  input  logic              wr_en,
  input  logic [DATA_W-1:0] wr_data,
  output logic              full,
  // read domain
  input  logic              rd_clk,
  input  logic              rd_rst_n,
  input  logic              rd_en,
  output logic [DATA_W-1:0] rd_data,
  output logic              empty
);

  localparam DEPTH = 1 << ADDR_W;

  logic [DATA_W-1:0] mem [0:DEPTH-1];

  // write domain
  logic [ADDR_W:0] wbin, wgray;
  logic [ADDR_W:0] rgray_s1, rgray_s2;     // read pointer synchronized into the write domain
  wire  [ADDR_W:0] wbin_next  = wbin + {{ADDR_W{1'b0}}, (wr_en && !full)};
  wire  [ADDR_W:0] wgray_next = (wbin_next >> 1) ^ wbin_next;
  wire             full_val   = (wgray_next == {~rgray_s2[ADDR_W:ADDR_W-1], rgray_s2[ADDR_W-2:0]});

  always_ff @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) begin
      wbin  <= '0;
      wgray <= '0;
      full  <= 1'b0;
    end else begin
      if (wr_en && !full) mem[wbin[ADDR_W-1:0]] <= wr_data;
      wbin  <= wbin_next;
      wgray <= wgray_next;
      full  <= full_val;
    end
  end

  // read domain
  logic [ADDR_W:0] rbin, rgray;
  logic [ADDR_W:0] wgray_s1, wgray_s2;     // write pointer synchronized into the read domain
  wire  [ADDR_W:0] rbin_next  = rbin + {{ADDR_W{1'b0}}, (rd_en && !empty)};
  wire  [ADDR_W:0] rgray_next = (rbin_next >> 1) ^ rbin_next;
  wire             empty_val  = (rgray == wgray_s2);   // BUG: current read pointer instead of the next one

  always_ff @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) begin
      rbin  <= '0;
      rgray <= '0;
      empty <= 1'b1;
    end else begin
      rbin  <= rbin_next;
      rgray <= rgray_next;
      empty <= empty_val;
    end
  end

  assign rd_data = mem[rbin[ADDR_W-1:0]];   // first-word fall-through

  // synchronizers
  always_ff @(posedge wr_clk or negedge wr_rst_n) begin
    if (!wr_rst_n) {rgray_s2, rgray_s1} <= '0;
    else           {rgray_s2, rgray_s1} <= {rgray_s1, rgray};
  end

  always_ff @(posedge rd_clk or negedge rd_rst_n) begin
    if (!rd_rst_n) {wgray_s2, wgray_s1} <= '0;
    else           {wgray_s2, wgray_s1} <= {wgray_s1, wgray};
  end

  // Q7: a Gray pointer changes by at most one bit per clock of its own domain
  a_wgray_one_bit: assert property (@(posedge wr_clk) disable iff (!wr_rst_n)
    $countones(wgray ^ $past(wgray)) <= 1)
    else $error("a_wgray_one_bit: write pointer changed by more than one bit");

  a_rgray_one_bit: assert property (@(posedge rd_clk) disable iff (!rd_rst_n)
    $countones(rgray ^ $past(rgray)) <= 1)
    else $error("a_rgray_one_bit: read pointer changed by more than one bit");

endmodule
