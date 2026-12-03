// Drives the write and read port for one clock per item. The RAM has no reset.
class rm_driver extends uvm_driver #(rm_tlm);

  `uvm_component_utils(rm_driver)

  virtual ram_if  vif;
  int unsigned    n_cyc;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual ram_if)::get(this, "", "RAM_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ram_if RAM_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    rm_tlm req;
    repeat (3) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      @(posedge vif.clk);
      n_cyc++;
      `uvm_info(get_name(), $sformatf("STIMULUS clock #%0d: %s", n_cyc, req.convert2string()), UVM_HIGH)
      vif.wr_en   <= req.wr_en;
      vif.wr_addr <= req.wr_addr;
      vif.wr_data <= req.wr_data;
      vif.rd_en   <= req.rd_en;
      vif.rd_addr <= req.rd_addr;
      seq_item_port.item_done();
    end
  endtask

endclass
