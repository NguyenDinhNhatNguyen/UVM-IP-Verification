class uf_agent extends uvm_agent;

  `uvm_component_utils(uf_agent)

  uvm_sequencer #(uf_tlm)       sequencer;
  uf_driver                     driver;
  uf_monitor                    monitor;
  uvm_analysis_port #(uf_cycle) cyc_ap;
  uvm_analysis_port #(uf_tlm)   sent_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = uvm_sequencer #(uf_tlm)::type_id::create("sequencer", this);
    driver    = uf_driver::type_id::create("driver", this);
    monitor   = uf_monitor::type_id::create("monitor", this);
    cyc_ap    = new("cyc_ap", this);
    sent_ap   = new("sent_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    monitor.cyc_ap.connect(cyc_ap);
    driver.sent_ap.connect(sent_ap);
  endfunction

endclass
