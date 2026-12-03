class rm_cfg extends uvm_object;

  `uvm_object_utils(rm_cfg)

  int unsigned num_rand = 400;   // random clocks after the directed part

  function new(string name = "rm_cfg");
    super.new(name);
  endfunction

endclass
