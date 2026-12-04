class ic_env extends uvm_env;

  `uvm_component_utils(ic_env)

  ic_agent  agent;
  ic_sb     sb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = ic_agent::type_id::create("agent", this);
    sb    = ic_sb::type_id::create("sb", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.cyc_ap.connect(sb.cyc_imp);
    agent.slv_ap.connect(sb.slv_imp);
  endfunction

endclass
