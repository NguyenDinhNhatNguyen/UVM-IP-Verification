class dv_cfg extends uvm_object;

  `uvm_object_utils(dv_cfg)

  int unsigned num_rand = 150;   // random operations after the directed part

  function new(string name = "dv_cfg");
    super.new(name);
  endfunction

endclass
