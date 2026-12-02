class utx_cfg extends uvm_object;

  `uvm_object_utils(utx_cfg)

  int unsigned clks_per_bit = 87;  // must match the CLKS_PER_BIT parameter of the DUT instance in top.sv
  int unsigned num_write    = 20;

  function new(string name = "utx_cfg");
    super.new(name);
  endfunction

endclass
