// Resets the DUT, then drives in_valid, op, data and code for one clock per item.
class ec_driver extends uvm_driver #(ec_tlm);

  `uvm_component_utils(ec_driver)

  virtual ec_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_cyc, n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual ec_if)::get(this, "", "EC_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ec_if EC_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    ec_tlm req;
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
      vif.op       <= req.op;
      vif.data     <= req.data;
      vif.code     <= req.code;
      seq_item_port.item_done();
    end
  endtask

endclass
