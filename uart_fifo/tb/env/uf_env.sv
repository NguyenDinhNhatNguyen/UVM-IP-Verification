class uf_env extends uvm_env;

  `uvm_component_utils(uf_env)

  uf_agent  agent;
  uf_sb     sb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = uf_agent::type_id::create("agent", this);
    sb    = uf_sb::type_id::create("sb", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.cyc_ap.connect(sb.cyc_imp);
    agent.sent_ap.connect(sb.sent_imp);
  endfunction

endclass
