// Resets the DUT, then drives cfg_we and cfg_div for one clock per item (or resets the DUT again).
class cd_driver extends uvm_driver #(cd_tlm);

  `uvm_component_utils(cd_driver)

  virtual cd_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_cyc, n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual cd_if)::get(this, "", "CD_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual cd_if CD_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    cd_tlm req;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      if (req.reset) begin
        clk_rst_vif.do_reset(2);
        n_cyc++;
        seq_item_port.item_done();
        continue;
      end
      @(posedge vif.clk);
      n_cyc++;
      n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS clock #%0d: %s", n_cyc, req.convert2string()), UVM_HIGH)
      vif.cfg_we   <= req.we;
      vif.cfg_div  <= req.div;
      seq_item_port.item_done();
    end
  endtask

endclass
