// Directed corner transfers followed by random transfers. Outbound and inbound paths are checked.
// Plusargs: +NUM_XFER=<n> random transfers (default 20), +INBOUND=0 disables the inbound path.
class spi_demo_test extends spi_base_test;

  `uvm_component_utils(spi_demo_test)

  spi_demo_seq seq;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    int n, inb;
    super.build_phase(phase);
    if ($value$plusargs("NUM_XFER=%d", n))  tb_cfg.num_xfer   = n;
    if ($value$plusargs("INBOUND=%d", inb)) tb_cfg.inbound_en = inb;
    seq = spi_demo_seq::type_id::create("seq");
  endfunction

  task run_phase(uvm_phase phase);
    seq.num_xfer = tb_cfg.num_xfer;
    uvm_test_done.set_drain_time(this, 5000);
    phase.raise_objection(this, "spi test running");
    seq.start(env_h.master_agent.sequencer);
    phase.drop_objection(this, "spi test done");
  endtask

endclass
