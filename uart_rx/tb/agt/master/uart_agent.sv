class uart_agent #(type REQ = uvm_sequence_item, type RSP = uvm_sequence_item) extends uvm_agent;

  `uvm_component_param_utils(uart_agent #(REQ,RSP))

  typedef uart_driver #(REQ,RSP)   uart_driver_t;
  typedef uvm_sequencer #(REQ,RSP) uart_sequencer_t;

  uart_sequencer_t         sequencer;
  uart_driver_t            driver;
  uvm_analysis_port #(REQ) ref_ap;
  uvm_analysis_port #(REQ) cov_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = uart_sequencer_t::type_id::create("sequencer", this);
    driver    = uart_driver_t::type_id::create("driver", this);
    ref_ap    = new("ref_ap", this);
    cov_ap    = new("cov_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    driver.ref_ap.connect(ref_ap);
    driver.cov_ap.connect(cov_ap);
  endfunction

endclass
