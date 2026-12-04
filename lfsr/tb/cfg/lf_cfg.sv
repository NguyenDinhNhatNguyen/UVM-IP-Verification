class lf_cfg extends uvm_object;

  `uvm_object_utils(lf_cfg)

  int unsigned num_rand = 400;   // random clocks after the directed part

  function new(string name = "lf_cfg");
    super.new(name);
  endfunction

endclass
