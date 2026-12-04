class bs_agent extends uvm_agent;

  `uvm_component_utils(bs_agent)

  uvm_sequencer #(bs_tlm)       sequencer;
  bs_driver                     driver;
  bs_monitor                    monitor;
  uvm_analysis_port #(bs_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = uvm_sequencer #(bs_tlm)::type_id::create("sequencer", this);
    driver    = bs_driver::type_id::create("driver", this);
    monitor   = bs_monitor::type_id::create("monitor", this);
    cyc_ap    = new("cyc_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    monitor.cyc_ap.connect(cyc_ap);
  endfunction

endclass
