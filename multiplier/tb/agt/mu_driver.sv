// Resets the DUT, then drives in_valid, a and b for one clock per item.
class mu_driver extends uvm_driver #(mu_tlm);

  `uvm_component_utils(mu_driver)

  virtual mu_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_cyc, n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual mu_if)::get(this, "", "MU_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual mu_if MU_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    mu_tlm req;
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
      vif.a        <= req.a;
      vif.b        <= req.b;
      seq_item_port.item_done();
    end
  endtask

endclass
