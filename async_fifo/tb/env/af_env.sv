class af_env extends uvm_env;

  `uvm_component_utils(af_env)

  af_agent  agent;
  af_sb     sb;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = af_agent::type_id::create("agent", this);
    sb    = af_sb::type_id::create("sb", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.wr_ap.connect(sb.wr_imp);
    agent.rd_ap.connect(sb.rd_imp);
  endfunction

endclass
