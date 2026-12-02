// 6 corner bytes and num_write random bytes with random idle gaps. Plusarg +NUM_WRITE=<n> (default 20).
class utx_demo_test extends utx_base_test;

  `uvm_component_utils(utx_demo_test)

  utx_demo_seq seq;
  bit          with_busy = 0;   // utx_busy_test sets this

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = utx_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    int n;
    if ($value$plusargs("NUM_WRITE=%d", n)) tb_cfg.num_write = n;
    seq.num_write = tb_cfg.num_write;
    seq.with_busy = with_busy;
    uvm_test_done.set_drain_time(this, 20000);
    phase.raise_objection(this, "utx test running");
    seq.start(env_h.agent.sequencer);
    phase.drop_objection(this, "utx test done");
  endtask

endclass
