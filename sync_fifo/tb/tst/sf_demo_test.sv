// Directed fill/drain/boundary traffic followed by random clocks. Plusarg +NUM_RAND=<n> (default 300).
class sf_demo_test extends sf_base_test;

  `uvm_component_utils(sf_demo_test)

  sf_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = sf_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    seq.depth    = tb_cfg.depth;
    seq.num_rand = tb_cfg.num_rand;
    phase.raise_objection(this, "sf test running");
    seq.start(env_h.agent.sequencer);
    repeat (10) @(posedge env_h.agent.driver.vif.clk);   // let the monitor see the last clocks
    phase.drop_objection(this, "sf test done");
  endtask

endclass
