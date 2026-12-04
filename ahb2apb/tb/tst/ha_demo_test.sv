// Single transfers, wait states, back to back, IDLE, BUSY, not selected, ERROR responses, then random transfers. Plusarg +NUM_RAND=<n> (default 300).
class ha_demo_test extends ha_base_test;

  `uvm_component_utils(ha_demo_test)

  ha_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = ha_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    seq.num_rand = tb_cfg.num_rand;
    phase.raise_objection(this, "ha test running");
    seq.start(env_h.agent.sequencer);
    repeat (40) @(posedge env_h.agent.driver.vif.clk);   // let the last transfer finish
    phase.drop_objection(this, "ha test done");
  endtask

endclass
