class uf_cfg extends uvm_object;

  `uvm_object_utils(uf_cfg)

  int unsigned num_rand = 3000;  // random clocks after the directed part

  function new(string name = "uf_cfg");
    super.new(name);
  endfunction

endclass
