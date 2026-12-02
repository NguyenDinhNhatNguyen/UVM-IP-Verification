class spi_slave_agent extends uvm_agent;

  `uvm_component_utils(spi_slave_agent)

  spi_slave_monitor                monitor;
  spi_slave_driver                 driver;
  uvm_analysis_port #(spi_obs_tlm) act_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    monitor = spi_slave_monitor::type_id::create("monitor", this);
    driver  = spi_slave_driver::type_id::create("driver", this);
    act_ap  = new("act_ap", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    monitor.act_ap.connect(act_ap);
  endfunction

endclass
