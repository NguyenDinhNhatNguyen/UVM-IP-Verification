// Directed frames in the four SPI modes, multi byte frames, aborted frames, then random frames. Plusarg +NUM_RAND=<n> (default 60).
class ss_demo_test extends ss_base_test;

  `uvm_component_utils(ss_demo_test)

  ss_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = ss_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    seq.num_rand = tb_cfg.num_rand;
    phase.raise_objection(this, "lf test running");
    seq.start(env_h.agent.sequencer);
    repeat (10) @(posedge env_h.agent.driver.vif.clk);   // let the monitor see the last clocks
    phase.drop_objection(this, "lf test done");
  endtask

endclass
