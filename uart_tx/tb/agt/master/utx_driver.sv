// Waits until the transmitter is idle, then pulses i_Tx_DV for one clock with the byte on i_Tx_Byte.
class utx_driver extends uvm_driver #(utx_tlm);

  `uvm_component_utils(utx_driver)

  virtual utx_if  vif;
  uvm_analysis_port #(utx_tlm) ref_ap;  // byte that must come out on o_Tx_Serial
  uvm_analysis_port #(utx_tlm) cov_ap;
  int unsigned n_frame;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ref_ap = new("ref_ap", this);
    cov_ap = new("cov_ap", this);
    if (!uvm_config_db #(virtual utx_if)::get(this, "", "UTX_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual utx_if UTX_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    utx_tlm req;
    repeat (3) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      send(req);
      seq_item_port.item_done();
    end
  endtask

  task send(utx_tlm req);
    // idle means active and done are both low
    while (vif.o_Tx_Active !== 1'b0 || vif.o_Tx_Done !== 1'b0) @(posedge vif.clk);
    repeat (req.idle_clks) @(posedge vif.clk);
    n_frame++;
    `uvm_info(get_name(), $sformatf("STIMULUS frame #%0d: send byte 0x%02h (%s)", n_frame, req.data,
              req.spurious ? "with extra i_Tx_DV during the frame" : "plain"), UVM_NONE)
    ref_ap.write(req);
    cov_ap.write(req);
    vif.i_Tx_Byte <= req.data;
    vif.i_Tx_DV   <= 1;
    @(posedge vif.clk);
    vif.i_Tx_DV   <= 0;
    if (req.spurious) begin
      repeat (req.spurious_at) @(posedge vif.clk);
      `uvm_info(get_name(), $sformatf("STIMULUS frame #%0d: extra i_Tx_DV with byte 0x%02h while active=%0b (must be ignored)",
                n_frame, req.spurious_data, vif.o_Tx_Active), UVM_NONE)
      vif.i_Tx_Byte <= req.spurious_data;
      vif.i_Tx_DV   <= 1;
      @(posedge vif.clk);
      vif.i_Tx_DV   <= 0;
    end
    // hold the sequence until the frame is finished, so the test cannot end in the middle of a frame
    while (vif.o_Tx_Done !== 1'b1) @(posedge vif.clk);
  endtask

endclass
