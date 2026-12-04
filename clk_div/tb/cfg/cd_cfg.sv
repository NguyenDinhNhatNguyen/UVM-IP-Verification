class cd_cfg extends uvm_object;

  `uvm_object_utils(cd_cfg)

  int unsigned num_rand = 200;   // random writes after the directed part

  function new(string name = "cd_cfg");
    super.new(name);
  endfunction

endclass
