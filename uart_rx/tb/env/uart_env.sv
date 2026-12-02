class uart_env #(type REQ = uvm_sequence_item, type RSP = uvm_sequence_item) extends uvm_env;

  `uvm_component_param_utils(uart_env #(REQ,RSP))

  typedef uart_agent #(REQ,RSP)    uart_agent_t;
  typedef uart_slave_agent #(REQ)  uart_slave_agent_t;
  typedef uart_sb #(REQ)           uart_sb_t;

  uart_agent_t       master_agent;
  uart_slave_agent_t slave_agent;
  uart_sb_t          sb;
  uart_cov #(REQ)    cov;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    master_agent = uart_agent_t::type_id::create("master_agent", this);
    slave_agent  = uart_slave_agent_t::type_id::create("slave_agent", this);
    sb           = uart_sb_t::type_id::create("sb", this);
    cov          = uart_cov #(REQ)::type_id::create("cov", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    master_agent.ref_ap.connect(sb.ref_ap_fifo.analysis_export);
    slave_agent.act_ap.connect(sb.act_ap_fifo.analysis_export);
    master_agent.cov_ap.connect(cov.cov_imp);
  endfunction

endclass
