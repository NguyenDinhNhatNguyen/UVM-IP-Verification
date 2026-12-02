class uart_slave_agent #(type REQ = uvm_sequence_item) extends uvm_agent;

  `uvm_component_param_utils(uart_slave_agent #(REQ))

  typedef uart_slave_monitor #(REQ) uart_slave_monitor_t;
  uart_slave_monitor_t     monitor;
  uvm_analysis_port #(REQ) act_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    monitor = uart_slave_monitor_t::type_id::create("monitor", this);
    act_ap  = new("act_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    monitor.act_ap.connect(act_ap);
  endfunction

endclass
