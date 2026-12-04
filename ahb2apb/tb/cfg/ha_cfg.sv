class ha_cfg extends uvm_object;

  `uvm_object_utils(ha_cfg)

  int unsigned num_rand = 300;   // random clocks after the directed part

  function new(string name = "ha_cfg");
    super.new(name);
  endfunction

endclass
