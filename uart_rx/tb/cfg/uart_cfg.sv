class uart_cfg extends uvm_object;

  `uvm_object_utils(uart_cfg)

  int unsigned num_write     = 20;
  int unsigned clks_per_bit  = 88;  // TB bit time (DUT uses 87)
  int unsigned max_idle_bits = 10;

  function new(string name = "uart_cfg");
    super.new(name);
  endfunction

endclass
