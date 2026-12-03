// Corner operands for every operation, shifts, gaps, then random operations. Plusarg +NUM_RAND=<n> (default 400).
class al_demo_test extends al_base_test;

  `uvm_component_utils(al_demo_test)

  al_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = al_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    seq.num_rand = tb_cfg.num_rand;
    phase.raise_objection(this, "al test running");
    seq.start(env_h.agent.sequencer);
    repeat (10) @(posedge env_h.agent.driver.vif.clk);   // let the pipeline drain
    phase.drop_objection(this, "al test done");
  endtask

endclass
