// Corner words on every channel, a burst that fills the queue, then random requests. Plusarg +NUM_RAND=<n> (default 60).
class mx_demo_test extends mx_base_test;

  `uvm_component_utils(mx_demo_test)

  mx_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = mx_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    seq.num_rand = tb_cfg.num_rand;
    phase.raise_objection(this, "mx test running");
    seq.start(env_h.agent.sequencer);
    repeat (80) @(posedge env_h.agent.driver.vif.clk);   // 6 words x 4 beats plus margin to drain the queue
    phase.drop_objection(this, "mx test done");
  endtask

endclass
