class bs_base_test extends uvm_test;

  `uvm_component_utils(bs_base_test)

  bs_env  env_h;
  bs_cfg  tb_cfg;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tb_cfg = bs_cfg::type_id::create("tb_cfg");
    uvm_config_db #(bs_cfg)::set(this, "*", "TB_CONFIG", tb_cfg);
    env_h = bs_env::type_id::create("env", this);
  endfunction

endclass
