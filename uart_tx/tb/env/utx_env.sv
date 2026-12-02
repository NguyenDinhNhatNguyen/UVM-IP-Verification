class utx_env extends uvm_env;

  `uvm_component_utils(utx_env)

  utx_agent    agent;     // drives i_Tx_DV and i_Tx_Byte
  utx_monitor  monitor;   // decodes o_Tx_Serial
  utx_sb       sb;
  utx_cov      cov;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent   = utx_agent::type_id::create("agent", this);
    monitor = utx_monitor::type_id::create("monitor", this);
    sb      = utx_sb::type_id::create("sb", this);
    cov     = utx_cov::type_id::create("cov", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.ref_ap.connect(sb.ref_fifo.analysis_export);
    monitor.act_ap.connect(sb.act_fifo.analysis_export);
    agent.cov_ap.connect(cov.cov_imp);
  endfunction

endclass
