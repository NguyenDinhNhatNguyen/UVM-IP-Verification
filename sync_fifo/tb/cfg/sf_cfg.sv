class sf_cfg extends uvm_object;

  `uvm_object_utils(sf_cfg)

  int unsigned depth    = 16;   // must match DEPTH of the DUT instance in top.sv
  int unsigned num_rand = 300;  // random clocks after the directed part

  function new(string name = "sf_cfg");
    super.new(name);
  endfunction

endclass
