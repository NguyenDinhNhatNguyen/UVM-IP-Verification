// Resets the DUT, then drives wr_en, wr_data and rd_en for one clock per item.
class sf_driver extends uvm_driver #(sf_tlm);

  `uvm_component_utils(sf_driver)

  virtual fifo_if     vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_cyc;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual fifo_if)::get(this, "", "FIFO_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual fifo_if FIFO_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    sf_tlm req;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      @(posedge vif.clk);
      n_cyc++;
      vif.wr_en   <= req.wr_en;
      vif.rd_en   <= req.rd_en;
      vif.wr_data <= req.wr_data;
      seq_item_port.item_done();
    end
  endtask

endclass
