// Test configuration and the behaviour of the slave model. The sequence changes the slave fields only
// between transfers (it waits for the end of each transfer first).
class ic_cfg extends uvm_object;

  `uvm_object_utils(ic_cfg)

  int unsigned num_rand = 120;     // random transfers after the directed part

  // slave model
  bit [6:0]    slave_addr   = 7'h2A;
  bit          no_slave     = 0;       // 1: nobody answers, the address byte gets a NACK
  bit [15:0]   nack_mask    = 16'h0;   // bit i = 1: the slave NACKs write data byte i of the transfer (byte 0 is the first data byte)
  bit [7:0]    rd_base      = 8'h10;   // read data byte n of a transfer is rd_base + n
  int unsigned stretch_max  = 0;       // 0: no clock stretching, else the slave may hold SCL low up to this many clocks after a falling edge
  int unsigned stretch_pct  = 30;      // chance in percent that a falling edge is stretched

  function new(string name = "ic_cfg");
    super.new(name);
  endfunction

endclass
