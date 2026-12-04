// Resets the DUT, then plays the source: for every item waits `gap` source clocks, offers the word until it is
// accepted, then drives garbage on src_data. A watchdog reports a word that is not accepted within 2000 ns.
class ch_driver extends uvm_driver #(ch_tlm);

  `uvm_component_utils(ch_driver)

  virtual ch_if vif;
  int unsigned  n_send;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual ch_if)::get(this, "", "CH_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ch_if CH_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    ch_tlm req;
    repeat (3) @(posedge vif.src_clk);
    vif.do_reset();
    forever begin
      seq_item_port.get_next_item(req);
      `uvm_info(get_name(), $sformatf("STIMULUS #%0d: %s", ++n_send, req.convert2string()), UVM_HIGH)
      case (req.op)
        OP_CLK:  vif.set_clk(req.src_period, req.dst_period);
        OP_SEND: send(req.data, req.gap);
      endcase
      seq_item_port.item_done();
    end
  endtask

  task send(bit [31:0] d, int unsigned gap);
    real     t0;
    bit      acc = 0;
    repeat (gap) @(posedge vif.src_clk);
    @(posedge vif.src_clk);
    vif.src_valid <= 1'b1;
    vif.src_data  <= d;
    t0 = vif.now_ns();
    // the accept is the edge where src_valid and src_ready are both 1 (values before the edge)
    forever begin
      @(posedge vif.src_clk);
      if (vif.src_valid && vif.src_ready === 1'b1) break;
      if (vif.now_ns() - t0 > 2000.0) begin
        `uvm_error(get_name(), $sformatf("src_ready did not return within 2000 ns for word 0x%08h", d))
        break;
      end
    end
    vif.src_valid <= 1'b0;
    vif.src_data  <= $urandom;     // C6: the word must not be affected
  endtask

endclass
