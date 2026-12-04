class ss_env extends uvm_env;

  `uvm_component_utils(ss_env)

  ss_agent  agent;
  ss_sb     sb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = ss_agent::type_id::create("agent", this);
    sb    = ss_sb::type_id::create("sb", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.cyc_ap.connect(sb.cyc_imp);
    agent.byte_ap.connect(sb.byte_imp);
    agent.fend_ap.connect(sb.fend_imp);
  endfunction

endclass
