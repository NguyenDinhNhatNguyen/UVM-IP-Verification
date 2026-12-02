class uart_base_test extends uvm_test;

  `uvm_component_utils(uart_base_test)

  typedef uart_env #(uart_tlm,uart_tlm) env_t;
  env_t    env_h;
  uart_cfg tb_cfg;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tb_cfg = uart_cfg::type_id::create("tb_cfg");
    uvm_config_db #(uart_cfg)::set(this, "*", "TB_CONFIG", tb_cfg);
    env_h = env_t::type_id::create("env", this);
  endfunction

endclass
