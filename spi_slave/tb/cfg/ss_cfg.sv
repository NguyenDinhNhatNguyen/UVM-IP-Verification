class ss_cfg extends uvm_object;

  `uvm_object_utils(ss_cfg)

  int unsigned num_rand = 60;    // random frames after the directed part

  function new(string name = "ss_cfg");
    super.new(name);
  endfunction

endclass
