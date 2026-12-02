class utx_agent extends uvm_agent;

  `uvm_component_utils(utx_agent)

  uvm_sequencer #(utx_tlm)     sequencer;
  utx_driver                   driver;
  uvm_analysis_port #(utx_tlm) ref_ap;
  uvm_analysis_port #(utx_tlm) cov_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = uvm_sequencer #(utx_tlm)::type_id::create("sequencer", this);
    driver    = utx_driver::type_id::create("driver", this);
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
