class ss_base_test extends uvm_test;

  `uvm_component_utils(ss_base_test)

  ss_env  env_h;
  ss_cfg  tb_cfg;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tb_cfg = ss_cfg::type_id::create("tb_cfg");
    uvm_config_db #(ss_cfg)::set(this, "*", "TB_CONFIG", tb_cfg);
    env_h = ss_env::type_id::create("env", this);
  endfunction

endclass
