class spi_cfg extends uvm_object;

  `uvm_object_utils(spi_cfg)

  int unsigned num_xfer     = 20;   // random transfers after the directed ones
  bit          inbound_en   = 1;    // 1: slave model drives miso and Rx registers are checked
  int unsigned poll_timeout = 5000; // max reads of CTRL while waiting for GO_BSY to clear

  function new(string name = "spi_cfg");
    super.new(name);
  endfunction

endclass
