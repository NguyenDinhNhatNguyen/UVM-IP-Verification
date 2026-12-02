// One SPI transfer: what the master writes (tx), what the slave model sends (miso) and the
// configuration of the transfer. rx is filled by the driver after reading the Rx registers.
class spi_tlm extends uvm_sequence_item;

  `uvm_object_utils(spi_tlm)

  rand bit [127:0]  tx;        // written to Tx0..Tx3, expected on mosi_pad_o
  rand bit [127:0]  miso;      // shifted in by the slave model on miso_pad_i, expected in Rx0..Rx3
  rand int unsigned char_len;  // bits per transfer, 1..128 (CTRL[6:0] = 0 means 128)
  rand bit          lsb;       // CTRL.LSB
  rand bit          tx_neg;    // CTRL.Tx_NEG: mosi changes on the falling edge of sclk
  rand bit          rx_neg;    // CTRL.Rx_NEG: miso is sampled on the falling edge of sclk
  rand int unsigned divider;   // DIVIDER register
  rand bit [7:0]    ss;        // SS register (one-hot)
  bit [127:0]       rx;        // read back from Rx0..Rx3
  int unsigned      id;

  constraint c_len {
    char_len dist {1 := 3, 8 := 3, 32 := 3, 33 := 3, 64 := 3, 128 := 3,
                   [2:7] :/ 3, [9:31] :/ 6, [34:63] :/ 6, [65:127] :/ 6};
  }
  constraint c_div { divider inside {[1:7]}; }
  constraint c_ss  { ss inside {8'h01, 8'h02, 8'h04, 8'h08, 8'h10, 8'h20, 8'h40, 8'h80}; }

  function new(string name = "spi_tlm");
    super.new(name);
  endfunction

  // Mask of the valid bits
  function bit [127:0] mask();
    bit [127:0] m = '1;
    if (char_len < 128) m = (128'd1 << char_len) - 128'd1;
    return m;
  endfunction

  // CTRL register value: ASS = 1, IE = 0
  function bit [31:0] ctrl(bit go);
    bit [6:0] len7 = char_len[6:0];  // 128 -> 0
    return {18'b0, 1'b1, 1'b0, lsb, tx_neg, rx_neg, go, 1'b0, len7};
  endfunction

  function void do_copy(uvm_object rhs);
    spi_tlm t;
    super.do_copy(rhs);
    $cast(t, rhs);
    tx = t.tx; miso = t.miso; char_len = t.char_len; lsb = t.lsb;
    tx_neg = t.tx_neg; rx_neg = t.rx_neg; divider = t.divider; ss = t.ss;
    rx = t.rx; id = t.id;
  endfunction

  function string convert2string();
    return $sformatf("char_len=%0d lsb=%0b tx_neg=%0b rx_neg=%0b divider=%0d ss=0x%02h",
                     char_len, lsb, tx_neg, rx_neg, divider, ss);
  endfunction

endclass

// What the slave monitor saw on the SPI pins during one transfer
class spi_obs_tlm extends uvm_sequence_item;

  `uvm_object_utils(spi_obs_tlm)

  bit       pos_q[$];   // mosi sampled at every rising edge of sclk
  bit       neg_q[$];   // mosi sampled at every falling edge of sclk
  bit [7:0] ss_seen;    // ss_pad_o when the transfer started

  function new(string name = "spi_obs_tlm");
    super.new(name);
  endfunction

endclass
