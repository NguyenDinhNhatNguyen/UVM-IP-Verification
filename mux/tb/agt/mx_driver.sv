// Resets the DUT, then drives requests on the falling clock edge, so the DUT samples them on the next rising edge.
// A request is raised only while q_full is 0. When the next item is ready right away the request stays high
// (back-to-back requests), otherwise in_req goes low.
class mx_driver extends uvm_driver #(mx_tlm);

  `uvm_component_utils(mx_driver)

  virtual mux_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_req;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual mux_if)::get(this, "", "MUX_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual mux_if MUX_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    mx_tlm req;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    @(negedge vif.clk);
    forever begin
      seq_item_port.try_next_item(req);
      if (req == null) begin
        vif.in_req = 0;
        @(negedge vif.clk);
      end else begin
        repeat (req.idle_clks) begin vif.in_req = 0; @(negedge vif.clk); end
        while (vif.q_full === 1'b1) begin vif.in_req = 0; @(negedge vif.clk); end
        n_req++;
        `uvm_info(get_name(), $sformatf("STIMULUS request #%0d: %s", n_req, req.convert2string()), UVM_NONE)
        vif.in_chan = req.chan;
        vif.in_data = req.data;
        vif.in_req  = 1;
        seq_item_port.item_done();
        @(negedge vif.clk);   // the request is sampled at the rising edge in between
      end
    end
  endtask

endclass
