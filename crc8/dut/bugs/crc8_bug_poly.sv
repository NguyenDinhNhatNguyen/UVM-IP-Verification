// Byte-wise CRC-8, polynomial 0x07, init 0x00, no reflection, no final XOR. See docs/spec.md.
module crc8 (
  input  logic       clk,
  input  logic       rst,        // synchronous, active high
  input  logic       start,
  input  logic       in_valid,
  input  logic [7:0] in_data,
  output logic [7:0] crc,
  output logic       crc_valid
);

  localparam logic [7:0] POLY = 8'h31;   // BUG: wrong polynomial

  function automatic logic [7:0] update(input logic [7:0] c, input logic [7:0] d);
    logic [7:0] r;
    r = c ^ d;
    for (int i = 0; i < 8; i++)
      r = r[7] ? ((r << 1) ^ POLY) : (r << 1);
    return r;
  endfunction

  always_ff @(posedge clk) begin
    if (rst) begin
      crc       <= 8'h00;
      crc_valid <= 1'b0;
    end else begin
      crc_valid <= in_valid;
      if (in_valid)   crc <= update(start ? 8'h00 : crc, in_data);
      else if (start) crc <= 8'h00;
    end
  end

endmodule
