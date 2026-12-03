// Write domain driver: the write driver resets both domains, then asserts wr_en with random data for the
// phases it receives. The enable is asserted also while full, so that dropped writes are tested.
class af_wr_driver extends uvm_driver #(af_tlm);

  `uvm_component_utils(af_wr_driver)

  virtual afifo_if vif;
  int unsigned     n_cyc;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual afifo_if)::get(this, "", "AFIFO_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual afifo_if AFIFO_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    af_tlm req;
    repeat (3) @(posedge vif.wr_clk);
    vif.do_reset();
    forever begin
      seq_item_port.try_next_item(req);
      if (req == null) begin
        @(posedge vif.wr_clk);
        vif.wr_en <= 0;
      end else begin
        `uvm_info(get_name(), $sformatf("STIMULUS write phase: %s", req.convert2string()), UVM_NONE)
        repeat (req.cycles) begin
          @(posedge vif.wr_clk);
          n_cyc++;
          vif.wr_en   <= ($urandom_range(99) < req.prob);
          vif.wr_data <= $urandom;
        end
        seq_item_port.item_done();
      end
    end
  endtask

endclass

// Read domain driver: asserts rd_en for the phases it receives, also while empty
class af_rd_driver extends uvm_driver #(af_tlm);

  `uvm_component_utils(af_rd_driver)

  virtual afifo_if vif;
  int unsigned     n_cyc;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual afifo_if)::get(this, "", "AFIFO_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual afifo_if AFIFO_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    af_tlm req;
    wait (vif.reset_done);
    forever begin
      seq_item_port.try_next_item(req);
      if (req == null) begin
        @(posedge vif.rd_clk);
        vif.rd_en <= 0;
      end else begin
        `uvm_info(get_name(), $sformatf("STIMULUS read phase: %s", req.convert2string()), UVM_NONE)
        repeat (req.cycles) begin
          @(posedge vif.rd_clk);
          n_cyc++;
          vif.rd_en <= ($urandom_range(99) < req.prob);
        end
        seq_item_port.item_done();
      end
    end
  endtask

endclass
