// Write and read traffic in phases on the two independent clocks, then a final drain of the FIFO.
// Clock configuration: plusargs +WR_PERIOD=<ns> +RD_PERIOD=<ns> +RD_OFFSET=<ns>.
class af_demo_test extends af_base_test;

  `uvm_component_utils(af_demo_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    af_phase_seq wr_s, rd_s, dr_s;
    wr_s = af_demo_seq::wr_phases();
    rd_s = af_demo_seq::rd_phases();
    dr_s = af_demo_seq::drain();
    phase.raise_objection(this, "af test running");
    fork
      wr_s.start(env_h.agent.wr_sequencer);
      rd_s.start(env_h.agent.rd_sequencer);
    join
    dr_s.start(env_h.agent.rd_sequencer);
    repeat (20) @(posedge env_h.agent.rd_driver.vif.rd_clk);
    phase.drop_objection(this, "af test done");
  endtask

endclass
