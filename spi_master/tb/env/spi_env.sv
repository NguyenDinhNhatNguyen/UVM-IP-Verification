class spi_env extends uvm_env;

  `uvm_component_utils(spi_env)

  spi_agent        master_agent;   // APB master: stimulus
  spi_slave_agent  slave_agent;    // SPI slave: monitor (outbound) and miso model (inbound)
  spi_out_sb       out_sb;
  spi_in_sb        in_sb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    master_agent = spi_agent::type_id::create("master_agent", this);
    slave_agent  = spi_slave_agent::type_id::create("slave_agent", this);
    out_sb       = spi_out_sb::type_id::create("out_sb", this);
    in_sb        = spi_in_sb::type_id::create("in_sb", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    master_agent.out_ref_ap.connect(out_sb.ref_fifo.analysis_export);
    slave_agent.act_ap.connect(out_sb.act_fifo.analysis_export);
    master_agent.slave_ap.connect(slave_agent.driver.stim_fifo.analysis_export);
    master_agent.in_ap.connect(in_sb.in_fifo.analysis_export);
  endfunction

endclass
