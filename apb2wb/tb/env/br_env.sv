class br_env extends uvm_env;

  `uvm_component_utils(br_env)

  br_agent  agent;
  br_sb     sb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = br_agent::type_id::create("agent", this);
    sb    = br_sb::type_id::create("sb", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.cyc_ap.connect(sb.cyc_imp);
    agent.plan_ap.connect(sb.plan_imp);
  endfunction

endclass
