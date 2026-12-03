class af_cfg extends uvm_object;

  `uvm_object_utils(af_cfg)

  int unsigned depth       = 16;   // 2^ADDR_W of the DUT instance in top.sv
  int unsigned flag_bound  = 6;    // clocks a flag may stay wrong (spec: 4, plus margin)

  function new(string name = "af_cfg");
    super.new(name);
  endfunction

endclass
