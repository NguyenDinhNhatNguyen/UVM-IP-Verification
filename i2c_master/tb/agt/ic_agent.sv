class ic_agent extends uvm_agent;

  `uvm_component_utils(ic_agent)

  uvm_sequencer #(ic_tlm)           sequencer;
  ic_driver                         driver;
  ic_monitor                        monitor;
  ic_slave                          slave;
  uvm_analysis_port #(ic_cycle)     cyc_ap;
  uvm_analysis_port #(ic_slv_item)  slv_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = uvm_sequencer #(ic_tlm)::type_id::create("sequencer", this);
    driver    = ic_driver::type_id::create("driver", this);
    monitor   = ic_monitor::type_id::create("monitor", this);
    slave     = ic_slave::type_id::create("slave", this);
    cyc_ap    = new("cyc_ap", this);
    slv_ap    = new("slv_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    monitor.cyc_ap.connect(cyc_ap);
    slave.slv_ap.connect(slv_ap);
  endfunction

endclass
