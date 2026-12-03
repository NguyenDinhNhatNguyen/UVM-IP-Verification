class af_agent extends uvm_agent;

  `uvm_component_utils(af_agent)

  uvm_sequencer #(af_tlm)    wr_sequencer, rd_sequencer;
  af_wr_driver               wr_driver;
  af_rd_driver               rd_driver;
  af_monitor                 monitor;
  uvm_analysis_port #(af_ev) wr_ap, rd_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    wr_sequencer = uvm_sequencer #(af_tlm)::type_id::create("wr_sequencer", this);
    rd_sequencer = uvm_sequencer #(af_tlm)::type_id::create("rd_sequencer", this);
    wr_driver    = af_wr_driver::type_id::create("wr_driver", this);
    rd_driver    = af_rd_driver::type_id::create("rd_driver", this);
    monitor      = af_monitor::type_id::create("monitor", this);
    wr_ap        = new("wr_ap", this);
    rd_ap        = new("rd_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    wr_driver.seq_item_port.connect(wr_sequencer.seq_item_export);
    rd_driver.seq_item_port.connect(rd_sequencer.seq_item_export);
    monitor.wr_ap.connect(wr_ap);
    monitor.rd_ap.connect(rd_ap);
  endfunction

endclass
