class mx_agent extends uvm_agent;

  `uvm_component_utils(mx_agent)

  uvm_sequencer #(mx_tlm)       sequencer;
  mx_driver                     driver;
  mx_monitor                    monitor;
  uvm_analysis_port #(mx_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = uvm_sequencer #(mx_tlm)::type_id::create("sequencer", this);
    driver    = mx_driver::type_id::create("driver", this);
    monitor   = mx_monitor::type_id::create("monitor", this);
    cyc_ap    = new("cyc_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    monitor.cyc_ap.connect(cyc_ap);
  endfunction

endclass
