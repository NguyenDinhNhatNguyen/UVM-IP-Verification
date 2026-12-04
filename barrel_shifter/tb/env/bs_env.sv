class bs_env extends uvm_env;

  `uvm_component_utils(bs_env)

  bs_agent  agent;
  bs_sb     sb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = bs_agent::type_id::create("agent", this);
    sb    = bs_sb::type_id::create("sb", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.cyc_ap.connect(sb.cyc_imp);
  endfunction

endclass
