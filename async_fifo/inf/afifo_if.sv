//***************************************************************************************************************
// Interface of the asynchronous FIFO. It generates the two clocks and the two resets.
//   Plusargs (ns): +WR_PERIOD=<f> (default 10)  +RD_PERIOD=<f> (default 10)  +RD_OFFSET=<f> (default 0)
//***************************************************************************************************************
`timescale 1ns/1ps

interface afifo_if;

  logic       wr_clk = 1'b0, rd_clk = 1'b0;
  logic       wr_rst_n = 1'b0, rd_rst_n = 1'b0;
  // write domain
  logic       wr_en = 1'b0;
  logic [7:0] wr_data = 8'h00;
  wire        full;
  // read domain
  logic       rd_en = 1'b0;
  wire  [7:0] rd_data;
  wire        empty;

  real wr_period = 10.0, rd_period = 10.0, rd_offset = 0.0;
  bit  reset_done = 0;

  initial begin
    void'($value$plusargs("WR_PERIOD=%f", wr_period));
    void'($value$plusargs("RD_PERIOD=%f", rd_period));
    void'($value$plusargs("RD_OFFSET=%f", rd_offset));
    fork
      forever #(wr_period / 2.0) wr_clk = ~wr_clk;
      begin
        #(rd_offset);
        forever #(rd_period / 2.0) rd_clk = ~rd_clk;
      end
    join_none
  end

  // Both resets are low for 5 clocks of each domain and are released on a falling clock edge
  task do_reset();
    wr_rst_n = 1'b0;
    rd_rst_n = 1'b0;
    repeat (5) @(posedge wr_clk);
    repeat (5) @(posedge rd_clk);
    @(negedge wr_clk); wr_rst_n = 1'b1;
    @(negedge rd_clk); rd_rst_n = 1'b1;
    repeat (3) @(posedge wr_clk);
    reset_done = 1;
  endtask

  // the DUT registers are unknown until the first reset
  bit seen_wr, seen_rd;
  always @(posedge wr_clk) if (wr_rst_n === 1'b0) seen_wr <= 1'b1;
  always @(posedge rd_clk) if (rd_rst_n === 1'b0) seen_rd <= 1'b1;

  A_FULL_KNOWN: assert property (@(posedge wr_clk) disable iff (!wr_rst_n || !seen_wr)
    !$isunknown(full))
    else $error("A_FULL_KNOWN: full is X or Z");

  A_EMPTY_KNOWN: assert property (@(posedge rd_clk) disable iff (!rd_rst_n || !seen_rd)
    !$isunknown(empty))
    else $error("A_EMPTY_KNOWN: empty is X or Z");

  // Q1: empty during reset
  A_EMPTY_IN_RESET: assert property (@(posedge rd_clk) disable iff (!seen_rd)
    !rd_rst_n |-> empty)
    else $error("A_EMPTY_IN_RESET: empty is not 1 during reset");

  C_FULL:  cover property (@(posedge wr_clk) full);
  C_EMPTY: cover property (@(posedge rd_clk) $rose(empty));

endinterface
