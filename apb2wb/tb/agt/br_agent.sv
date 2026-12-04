class br_agent extends uvm_agent;

  `uvm_component_utils(br_agent)

  uvm_sequencer #(br_tlm)       sequencer;
  br_driver                     driver;
  br_monitor                    monitor;
  uvm_analysis_port #(br_cycle) cyc_ap;
  uvm_analysis_port #(br_tlm)   plan_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = uvm_sequencer #(br_tlm)::type_id::create("sequencer", this);
    driver    = br_driver::type_id::create("driver", this);
    monitor   = br_monitor::type_id::create("monitor", this);
    cyc_ap    = new("cyc_ap", this);
    plan_ap   = new("plan_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    monitor.cyc_ap.connect(cyc_ap);
    driver.plan_ap.connect(plan_ap);
  endfunction

endclass
