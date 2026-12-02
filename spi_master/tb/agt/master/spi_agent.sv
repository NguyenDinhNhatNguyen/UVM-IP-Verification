class spi_agent extends uvm_agent;

  `uvm_component_utils(spi_agent)

  uvm_sequencer #(spi_tlm)     sequencer;
  spi_driver                   driver;
  uvm_analysis_port #(spi_tlm) out_ref_ap;
  uvm_analysis_port #(spi_tlm) slave_ap;
  uvm_analysis_port #(spi_tlm) in_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer  = uvm_sequencer #(spi_tlm)::type_id::create("sequencer", this);
    driver     = spi_driver::type_id::create("driver", this);
    out_ref_ap = new("out_ref_ap", this);
    slave_ap   = new("slave_ap", this);
    in_ap      = new("in_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
    driver.out_ref_ap.connect(out_ref_ap);
    driver.slave_ap.connect(slave_ap);
    driver.in_ap.connect(in_ap);
  endfunction

endclass
