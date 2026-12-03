// Resets the DUT, then drives start, in_valid and in_data for one clock per item.
class cr_driver extends uvm_driver #(cr_tlm);

  `uvm_component_utils(cr_driver)

  virtual crc_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_cyc;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual crc_if)::get(this, "", "CRC_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual crc_if CRC_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    cr_tlm req;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      @(posedge vif.clk);
      n_cyc++;
      `uvm_info(get_name(), $sformatf("STIMULUS clock #%0d: %s", n_cyc, req.convert2string()), UVM_HIGH)
      vif.start    <= req.start;
      vif.in_valid <= req.valid;
      vif.in_data  <= req.data;
      seq_item_port.item_done();
    end
  endtask

endclass
