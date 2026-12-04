class br_base_test extends uvm_test;

  `uvm_component_utils(br_base_test)

  br_env  env_h;
  br_cfg  tb_cfg;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tb_cfg = br_cfg::type_id::create("tb_cfg");
    uvm_config_db #(br_cfg)::set(this, "*", "TB_CONFIG", tb_cfg);
    env_h = br_env::type_id::create("env", this);
  endfunction

endclass
