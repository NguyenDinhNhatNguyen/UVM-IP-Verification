// Resets the DUT, then drives start, dividend and divisor for one clock per item (or resets the DUT again).
class dv_driver extends uvm_driver #(dv_tlm);

  `uvm_component_utils(dv_driver)

  virtual dv_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_cyc, n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual dv_if)::get(this, "", "DV_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual dv_if DV_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    dv_tlm req;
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
      if (req.start) n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS clock #%0d: %s", n_cyc, req.convert2string()), UVM_HIGH)
      vif.start    <= req.start;
      vif.dividend <= req.a;
      vif.divisor  <= req.b;
      seq_item_port.item_done();
    end
  endtask

endclass
