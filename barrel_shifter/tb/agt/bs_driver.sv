// Resets the DUT, then drives in_valid, data, amt and mode for one clock per item.
class bs_driver extends uvm_driver #(bs_tlm);

  `uvm_component_utils(bs_driver)

  virtual bs_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_cyc, n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual bs_if)::get(this, "", "BS_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual bs_if BS_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    bs_tlm req;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      @(posedge vif.clk);
      n_cyc++;
      if (req.valid) n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS clock #%0d: %s", n_cyc, req.convert2string()), UVM_HIGH)
      vif.in_valid <= req.valid;
      vif.data     <= req.data;
      vif.amt      <= req.amt;
      vif.mode     <= req.mode;
      seq_item_port.item_done();
    end
  endtask

endclass
