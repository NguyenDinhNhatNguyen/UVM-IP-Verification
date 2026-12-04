// UART 8N1 with a 16 byte transmit FIFO and a 16 byte receive FIFO. DIV system clocks per bit. See docs/spec.md.
module uart_fifo #(parameter int DIV = 8) (
  input  logic       clk,
  input  logic       rst,         // synchronous, active high
  // transmit side
  input  logic       tx_push,
  input  logic [7:0] tx_din,
  output logic       tx_full,
  output logic       tx_empty,
  // receive side
  input  logic       rx_pop,
  output logic [7:0] rx_dout,     // head of the receive FIFO, valid while rx_empty = 0
  output logic       rx_full,
  output logic       rx_empty,
  // sticky flags
  input  logic       clr_flags,
  output logic       tx_ovf,
  output logic       rx_ovf,
  output logic       frame_err,
  // serial
  input  logic       rxd,
  output logic       txd
);

  // ---------------------------------------------------------------- FIFOs (5 bit pointers, 16 entries)
  logic [7:0] tmem [16];
  logic [7:0] rmem [16];
  logic [4:0] twp, trp, rwp, rrp;
  wire  [4:0] tcnt = twp - trp;
  wire  [4:0] rcnt = rwp - rrp;

  assign tx_full  = (tcnt == 5'd16);
  assign tx_empty = (tcnt == 5'd0);
  assign rx_full  = (rcnt == 5'd16);
  assign rx_empty = (rcnt == 5'd0);
  assign rx_dout  = rmem[rrp[3:0]];

  // ---------------------------------------------------------------- transmitter
  typedef enum logic [1:0] {T_IDLE, T_START, T_DATA, T_STOP} tstate_e;
  tstate_e    tst;
  logic [7:0] tsh;
  logic [3:0] tbit;
  logic [7:0] tc;

  wire t_at_end = (tc == DIV - 1);
  wire t_can_start = (tst == T_IDLE) || (tst == T_STOP && t_at_end);

  // ---------------------------------------------------------------- receiver
  typedef enum logic [1:0] {R_IDLE, R_START, R_DATA, R_STOP} rstate_e;
  rstate_e    rst_s;
  logic       r1, r2, armed;
  logic [7:0] rsh;
  logic [3:0] rbit;
  logic [7:0] rc;

  wire        rx_push_ok = !rx_full;

  always_ff @(posedge clk) begin
    if (rst) begin
      twp <= 5'd0; trp <= 5'd0; rwp <= 5'd0; rrp <= 5'd0;
      tst <= T_IDLE; tsh <= 8'h00; tbit <= 4'd0; tc <= 8'd0; txd <= 1'b1;
      rst_s <= R_IDLE; r1 <= 1'b1; r2 <= 1'b1; armed <= 1'b1; rsh <= 8'h00; rbit <= 4'd0; rc <= 8'd0;
      tx_ovf <= 1'b0; rx_ovf <= 1'b0; frame_err <= 1'b0;
    end else begin
      r1 <= rxd; r2 <= r1;

      // ---- TX FIFO write
      if (tx_push && !tx_full) begin tmem[twp[3:0]] <= tx_din; twp <= twp + 5'd1; end
      if (tx_push &&  tx_full) tx_ovf <= 1'b1;

      // ---- transmitter
      case (tst)
        T_IDLE:  ;
        T_START: if (t_at_end) begin tc <= 8'd0; txd <= tsh[0]; tsh <= {1'b1, tsh[7:1]}; tbit <= 4'd0; tst <= T_DATA; end
                 else tc <= tc + 8'd1;
        T_DATA:  if (t_at_end) begin
                   tc <= 8'd0;
                   if (tbit == 4'd7) begin txd <= 1'b1; tst <= T_STOP; end
                   else begin txd <= tsh[0]; tsh <= {1'b1, tsh[7:1]}; tbit <= tbit + 4'd1; end
                 end else tc <= tc + 8'd1;
        T_STOP:  if (t_at_end) begin tc <= 8'd0; tst <= T_IDLE; end
                 else tc <= tc + 8'd1;
      endcase
      if (t_can_start && !tx_empty) begin
        tsh <= tmem[trp[3:0]]; trp <= trp + 5'd1; txd <= 1'b0; tc <= 8'd0; tst <= T_START;
      end

      // ---- receiver
      case (rst_s)
        R_IDLE:  begin
                   if (r2) armed <= 1'b1;
                   else if (armed) begin rst_s <= R_START; rc <= 8'd0; end
                 end
        R_START: if (rc == DIV / 2 - 1) begin
                   rc <= 8'd0;
                   if (!r2) begin rst_s <= R_DATA; rbit <= 4'd0; end
                   else rst_s <= R_IDLE;
                 end else rc <= rc + 8'd1;
        R_DATA:  if (rc == DIV - 1) begin
                   rc <= 8'd0; rsh <= {r2, rsh[7:1]};
                   if (rbit == 4'd7) rst_s <= R_STOP;
                   rbit <= rbit + 4'd1;
                 end else rc <= rc + 8'd1;
        R_STOP:  if (rc == DIV - 1) begin
                   rc <= 8'd0; rst_s <= R_IDLE;
                   if (r2) begin
                     if (rx_push_ok) begin rmem[rwp[3:0]] <= rsh; rwp <= rwp + 5'd1; end
                     else rx_ovf <= 1'b1;
                   end else begin frame_err <= 1'b1; armed <= 1'b0; end
                 end else rc <= rc + 8'd1;
      endcase

      // ---- RX FIFO read
      if (rx_pop && !rx_empty) rrp <= rrp + 5'd1;

      // ---- clear of the sticky flags (a new event in the same clock wins, see the assignments above)
      if (clr_flags) begin
        if (!(tx_push && tx_full)) tx_ovf <= 1'b0;
        if (!(rst_s == R_STOP && rc == DIV - 1 && r2 && !rx_push_ok)) rx_ovf <= 1'b0;
        if (!(rst_s == R_STOP && rc == DIV - 1 && !r2)) frame_err <= 1'b0;
      end
    end
  end

endmodule
