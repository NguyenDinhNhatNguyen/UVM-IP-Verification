// Resets the DUT, then drives load, seed, en and taps for one clock per item (or resets the DUT again).
class lf_driver extends uvm_driver #(lf_tlm);

  `uvm_component_utils(lf_driver)

  virtual lf_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_cyc, n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual lf_if)::get(this, "", "LF_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual lf_if LF_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    lf_tlm req;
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
      if (req.en) n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS clock #%0d: %s", n_cyc, req.convert2string()), UVM_HIGH)
      vif.load     <= req.load;
      vif.seed     <= req.seed;
      vif.en       <= req.en;
      vif.taps     <= req.taps;
      seq_item_port.item_done();
    end
  endtask

endclass
