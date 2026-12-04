// Directed tests for registers, transfers, NACK, repeated START, interrupts, clock stretching and the prescaler, then random transfers.
// Plusarg +NUM_RAND=<n> (default 120).
class ic_demo_test extends ic_base_test;

  `uvm_component_utils(ic_demo_test)

  ic_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = ic_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    seq.num_rand = tb_cfg.num_rand;
    seq.cfg      = tb_cfg;
    phase.raise_objection(this, "ic test running");
    seq.start(env_h.agent.sequencer);
    repeat (10) @(posedge env_h.agent.driver.vif.clk);   // let the monitor see the last clocks
    phase.drop_objection(this, "ic test done");
  endtask

endclass
