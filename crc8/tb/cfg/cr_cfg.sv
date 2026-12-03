class cr_cfg extends uvm_object;

  `uvm_object_utils(cr_cfg)

  int unsigned num_rand = 60;   // random messages after the directed part

  function new(string name = "cr_cfg");
    super.new(name);
  endfunction

endclass
