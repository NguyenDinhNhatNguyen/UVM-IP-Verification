class br_cfg extends uvm_object;

  `uvm_object_utils(br_cfg)

  int unsigned num_rand = 400;   // random accesses after the directed part

  function new(string name = "br_cfg");
    super.new(name);
  endfunction

endclass
