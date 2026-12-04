class ch_cfg extends uvm_object;

  `uvm_object_utils(ch_cfg)

  int unsigned num_rand = 120;   // random clocks after the directed part

  function new(string name = "ch_cfg");
    super.new(name);
  endfunction

endclass
