class mx_cfg extends uvm_object;

  `uvm_object_utils(mx_cfg)

  int unsigned depth    = 6;    // outstanding words at which q_full is expected (rule M3)
  int unsigned num_rand = 60;   // random requests after the directed part

  function new(string name = "mx_cfg");
    super.new(name);
  endfunction

endclass
