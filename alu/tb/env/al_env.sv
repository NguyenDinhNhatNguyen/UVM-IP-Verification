class al_env extends uvm_env;

  `uvm_component_utils(al_env)

  al_agent  agent;
  al_sb     sb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = al_agent::type_id::create("agent", this);
    sb    = al_sb::type_id::create("sb", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.cyc_ap.connect(sb.cyc_imp);
  endfunction

endclass
