// BUG 2: in modes with cpha = 0 the first bit sent on miso is bit 6, the byte is shifted by one bit.
module spi_slave (
  input  logic       clk,        // system clock, at least 8 times faster than sclk
  input  logic       rst,        // synchronous, active high
  input  logic       sclk,
  input  logic       cs_n,
  input  logic       mosi,
  output logic       miso,       // high impedance while the slave is not selected
  input  logic       cpol,       // static while cs_n is low
  input  logic       cpha,       // static while cs_n is low
  input  logic [7:0] tx_data,    // byte sent to the master, static while cs_n is low
  output logic [7:0] rx_data,
  output logic       rx_valid    // one clock pulse when a byte is received
);

  logic cs1, cs2, cs_p, sk1, sk2, sk_p, mo1, mo2;
  logic [7:0] sh_rx, sh_tx;
  logic [2:0] cnt;
  logic       miso_r;

  wire active   = !cs2;
  wire cs_fall  = cs_p && !cs2;
  wire sk_edge  = sk2 ^ sk_p;
  wire leading  = sk_edge && (sk2 == !cpol);
  wire trailing = sk_edge && (sk2 == cpol);
  wire sample   = cpha ? trailing : leading;
  wire shift    = cpha ? leading  : trailing;

  assign miso = active ? miso_r : 1'bz;

  always_ff @(posedge clk) begin
    if (rst) begin
      cs1 <= 1'b1; cs2 <= 1'b1; cs_p <= 1'b1; sk1 <= 1'b0; sk2 <= 1'b0; sk_p <= 1'b0; mo1 <= 1'b0; mo2 <= 1'b0;
      sh_rx <= 8'h00; sh_tx <= 8'h00; cnt <= 3'd0; miso_r <= 1'b0; rx_data <= 8'h00; rx_valid <= 1'b0;
    end else begin
      cs1 <= cs_n; cs2 <= cs1; cs_p <= cs2;
      sk1 <= sclk; sk2 <= sk1; sk_p <= sk2;
      mo1 <= mosi; mo2 <= mo1;
      rx_valid <= 1'b0;

      if (cs_fall) begin
        cnt <= 3'd0;
        if (!cpha) begin miso_r <= tx_data[6]; sh_tx <= {tx_data[5:0], 2'b00}; end
        else       begin sh_tx <= tx_data; end
      end else if (active) begin
        if (sample) begin
          sh_rx <= {sh_rx[6:0], mo2};
          cnt   <= cnt + 3'd1;
          if (cnt == 3'd7) begin
            rx_data  <= {sh_rx[6:0], mo2};
            rx_valid <= 1'b1;
            sh_tx    <= tx_data;                   // next byte of the same frame
          end
        end
        if (shift) begin
          miso_r <= sh_tx[7];
          sh_tx  <= {sh_tx[6:0], 1'b0};
        end
      end
    end
  end

endmodule
