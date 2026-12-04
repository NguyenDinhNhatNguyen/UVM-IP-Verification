class db_cfg extends uvm_object;

  `uvm_object_utils(db_cfg)

  int unsigned num_rand = 300;   // random segments after the directed part

  function new(string name = "db_cfg");
    super.new(name);
  endfunction

endclass
