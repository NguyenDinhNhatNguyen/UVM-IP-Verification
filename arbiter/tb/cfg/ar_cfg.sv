class ar_cfg extends uvm_object;

  `uvm_object_utils(ar_cfg)

  int unsigned num_rand = 300;   // random clocks after the directed part

  function new(string name = "ar_cfg");
    super.new(name);
  endfunction

endclass
