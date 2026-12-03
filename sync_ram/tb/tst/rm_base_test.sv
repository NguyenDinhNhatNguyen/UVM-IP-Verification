class rm_base_test extends uvm_test;

  `uvm_component_utils(rm_base_test)

  rm_env  env_h;
  rm_cfg  tb_cfg;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tb_cfg = rm_cfg::type_id::create("tb_cfg");
    uvm_config_db #(rm_cfg)::set(this, "*", "TB_CONFIG", tb_cfg);
    env_h = rm_env::type_id::create("env", this);
  endfunction

endclass
