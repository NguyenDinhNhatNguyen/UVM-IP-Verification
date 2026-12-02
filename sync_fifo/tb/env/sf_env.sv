class sf_env extends uvm_env;

  `uvm_component_utils(sf_env)

  sf_agent  agent;
  sf_sb     sb;
  sf_cov    cov;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = sf_agent::type_id::create("agent", this);
    sb    = sf_sb::type_id::create("sb", this);
    cov   = sf_cov::type_id::create("cov", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.cyc_ap.connect(sb.cyc_imp);
    agent.cyc_ap.connect(cov.cov_imp);
  endfunction

endclass
