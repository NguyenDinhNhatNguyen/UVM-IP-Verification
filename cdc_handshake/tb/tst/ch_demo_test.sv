// Corner data, five clock ratios, waiting accepts, then random ratios, gaps and data. Plusarg +NUM_RAND=<n> (default 120).
class ch_demo_test extends ch_base_test;

  `uvm_component_utils(ch_demo_test)

  ch_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = ch_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_RAND=%d", n)) tb_cfg.num_rand = n;
    seq.num_rand = tb_cfg.num_rand;
    phase.raise_objection(this, "bs test running");
    seq.start(env_h.agent.sequencer);
    repeat (300) @(posedge env_h.agent.driver.vif.src_clk);   // let the last word arrive
    phase.drop_objection(this, "bs test done");
  endtask

endclass
