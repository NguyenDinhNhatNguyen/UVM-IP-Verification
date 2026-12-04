class ss_agent extends uvm_agent;

  `uvm_component_utils(ss_agent)

  uvm_sequencer #(ss_tlm)       sequencer;
  ss_driver                     driver;
  ss_monitor                    monitor;
  uvm_analysis_port #(ss_cycle)     cyc_ap;
  uvm_analysis_port #(ss_byte)      byte_ap;
  uvm_analysis_port #(ss_frame_end) fend_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = uvm_sequencer #(ss_tlm)::type_id::create("sequencer", this);
    driver    = ss_driver::type_id::create("driver", this);
    monitor   = ss_monitor::type_id::create("monitor", this);
    cyc_ap    = new("cyc_ap", this);
    byte_ap   = new("byte_ap", this);
    fend_ap   = new("fend_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    monitor.cyc_ap.connect(cyc_ap);
    monitor.byte_ap.connect(byte_ap);
    monitor.fend_ap.connect(fend_ap);
  endfunction

endclass
