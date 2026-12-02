//***************************************************************************************************************
// Interface of sync_fifo with the assertions for rules R1 to R9 of docs/spec.md
//***************************************************************************************************************
`timescale 1ns/1ps

interface fifo_if #(parameter int DATA_W = 8, parameter int DEPTH = 16) (input logic clk, input logic rst);

  logic [DATA_W-1:0]         wr_data;
  logic                      wr_en;
  logic                      rd_en;
  wire  [DATA_W-1:0]         rd_data;
  wire                       full;
  wire                       empty;
  wire  [$clog2(DEPTH):0]    count;
  wire                       overflow;
  wire                       underflow;

  initial begin
    wr_data = 0;
    wr_en   = 0;
    rd_en   = 0;
  end

  wire do_wr = wr_en && !full;
  wire do_rd = rd_en && !empty;

  // R8
  A_COUNT_RANGE: assert property (@(posedge clk) disable iff (rst || $isunknown(count)) count <= DEPTH)
    else $error("A_COUNT_RANGE: count above DEPTH");
  A_NOT_FULL_AND_EMPTY: assert property (@(posedge clk) disable iff (rst || $isunknown(count)) !(full && empty))
    else $error("A_NOT_FULL_AND_EMPTY: full and empty are both 1");
  // flags follow count (R2, R3)
  A_FULL_EQ: assert property (@(posedge clk) disable iff (rst || $isunknown(count)) full == (count == DEPTH))
    else $error("A_FULL_EQ: full does not match count == DEPTH");
  A_EMPTY_EQ: assert property (@(posedge clk) disable iff (rst || $isunknown(count)) empty == (count == 0))
    else $error("A_EMPTY_EQ: empty does not match count == 0");
  // R5: a dropped write does not change count (unless a read happens in the same clock)
  A_FULL_DROP: assert property (@(posedge clk) disable iff (rst || $isunknown(count))
    (wr_en && full && !rd_en) |=> count == $past(count))
    else $error("A_FULL_DROP: count changed on a dropped write");
  // R6
  A_EMPTY_HOLD: assert property (@(posedge clk) disable iff (rst || $isunknown(count))
    (rd_en && empty && !wr_en) |=> count == $past(count))
    else $error("A_EMPTY_HOLD: count changed on a dropped read");
  // R2, R3
  A_WRITE_INC: assert property (@(posedge clk) disable iff (rst || $isunknown(count))
    (do_wr && !do_rd) |=> count == $past(count) + 1'b1)
    else $error("A_WRITE_INC: count did not increase after a write");
  A_READ_DEC: assert property (@(posedge clk) disable iff (rst || $isunknown(count))
    (do_rd && !do_wr) |=> count == $past(count) - 1'b1)
    else $error("A_READ_DEC: count did not decrease after a read");
  // R7
  A_BOTH_SAME: assert property (@(posedge clk) disable iff (rst || $isunknown(count))
    (do_wr && do_rd) |=> count == $past(count))
    else $error("A_BOTH_SAME: count changed on a simultaneous write and read");
  // R9
  A_OVERFLOW_PULSE: assert property (@(posedge clk) disable iff (rst || $isunknown(count))
    overflow == $past(wr_en && full))
    else $error("A_OVERFLOW_PULSE: overflow does not follow a dropped write");
  A_UNDERFLOW_PULSE: assert property (@(posedge clk) disable iff (rst || $isunknown(count))
    underflow == $past(rd_en && empty))
    else $error("A_UNDERFLOW_PULSE: underflow does not follow a dropped read");

  C_FULL:      cover property (@(posedge clk) full);
  C_EMPTY:     cover property (@(posedge clk) empty);
  C_OVERFLOW:  cover property (@(posedge clk) overflow);
  C_UNDERFLOW: cover property (@(posedge clk) underflow);
  C_BOTH:      cover property (@(posedge clk) do_wr && do_rd);

endinterface
