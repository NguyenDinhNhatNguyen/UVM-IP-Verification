class uart_demo_test extends uart_base_test;

  `uvm_component_utils(uart_demo_test)

  typedef uart_demo_seq #(uart_tlm,uart_tlm) seq_t;
  seq_t seq;
  int   num_write = 20;
  bit   with_glitch = 0;  // err test overrides this

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    seq = seq_t::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    void'($value$plusargs("NUM_WRITE=%d", num_write));
    seq.num_write   = num_write;
    seq.with_glitch = with_glitch;
    uvm_test_done.set_drain_time(this, 20000);
    phase.raise_objection(this, "uart test running");
    seq.start(env_h.master_agent.sequencer);
    phase.drop_objection(this, "uart test done");
  endtask

endclass
