// BUG VARIANT 1. SECDED (extended Hamming, 39 bit codeword) encoder and decoder with one pipeline register. See docs/spec.md.
module ecc_secded (
  input  logic        clk,
  input  logic        rst,         // synchronous, active high
  input  logic        in_valid,
  input  logic        op,          // 0 = encode, 1 = decode
  input  logic [31:0] data,
  input  logic [38:0] code,
  output logic        out_valid,
  output logic [38:0] out_code,
  output logic [31:0] out_data,
  output logic        sec,
  output logic        ded,
  output logic [5:0]  pos
);

  int          ke, kd;
  logic [38:0] enc;
  logic [5:0]  syn;
  logic        par, d_sec, d_ded;
  logic [5:0]  d_pos;
  logic [38:0] fix;
  logic [31:0] d_data;

  // encode: data bits on the non power of two positions, check bits, then the overall parity at index 0
  always_comb begin
    enc = '0;
    ke  = 0;
    for (int p = 1; p <= 38; p++)
      if ((p & (p - 1)) != 0) begin enc[p] = data[ke]; ke++; end
    for (int j = 0; j < 6; j++)
      for (int p = 1; p <= 38; p++)
        if (((p >> j) & 1) != 0 && (p & (p - 1)) != 0) enc[1 << j] = enc[1 << j] ^ enc[p];
    enc[0] = ^enc[38:1];
  end

  // decode: syndrome = XOR of the positions of the bits that are 1, parity of all 39 bits
  always_comb begin
    syn = 6'd0;
    for (int p = 1; p <= 38; p++)
      if (code[p]) syn = syn ^ 6'(p);
    par   = ^code;
    fix   = code;
    d_sec = 1'b0;
    d_ded = 1'b0;
    d_pos = 6'd0;
    if (par) begin
      if (syn > 6'd38) d_ded = 1'b1;
      else begin
        d_sec = 1'b1;
        d_pos = syn;
        if (syn != 6'd38) fix[syn] = ~fix[syn];   // BUG: position 38 is not corrected
      end
    end else if (syn != 6'd0) d_ded = 1'b1;
    d_data = '0;
    kd     = 0;
    for (int p = 1; p <= 38; p++)
      if ((p & (p - 1)) != 0) begin d_data[kd] = fix[p]; kd++; end
  end

  always_ff @(posedge clk) begin
    if (rst) out_valid <= 1'b0;
    else     out_valid <= in_valid;
    if (in_valid) begin
      if (!op) out_code <= enc;
      else begin
        out_data <= d_data;
        sec      <= d_sec;
        ded      <= d_ded;
        pos      <= d_pos;
      end
    end
  end

endmodule
