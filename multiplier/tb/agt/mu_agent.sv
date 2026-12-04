class mu_agent extends uvm_agent;

  `uvm_component_utils(mu_agent)

  uvm_sequencer #(mu_tlm)       sequencer;
  mu_driver                     driver;
  mu_monitor                    monitor;
  uvm_analysis_port #(mu_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = uvm_sequencer #(mu_tlm)::type_id::create("sequencer", this);
    driver    = mu_driver::type_id::create("driver", this);
    monitor   = mu_monitor::type_id::create("monitor", this);
    cyc_ap    = new("cyc_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    monitor.cyc_ap.connect(cyc_ap);
  endfunction

endclass
