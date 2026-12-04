class ax_cfg extends uvm_object;

  `uvm_object_utils(ax_cfg)

  int unsigned num_rand = 400;   // random operations after the directed part

  function new(string name = "ax_cfg");
    super.new(name);
  endfunction

endclass
