class uart_slave_monitor #(type PKT = uvm_sequence_item) extends uvm_monitor;

  `uvm_component_param_utils(uart_slave_monitor #(PKT))

  virtual uart_if vif;
  uvm_analysis_port #(PKT) act_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    act_ap = new("act_ap", this);
    if (!uvm_config_db #(virtual uart_if)::get(this, "", "UART_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual uart_if UART_VIF")
  endfunction

  // Capture o_data on o_valid. rx_data must be 1 (stop bit) at that time.
  task capture;
    PKT pkt;
    int unsigned cnt = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst == 0 && vif.o_valid === 1'b1) begin
        if (vif.rx_data !== 1'b1)
          `uvm_error(get_name(), "Stop bit is not 1 when o_valid is high")
        pkt = PKT::type_id::create($sformatf("act_pkt_%0d", cnt++));
        pkt.data = vif.o_data;
        `uvm_info(get_name(), $sformatf("Captured o_data=0x%02x", pkt.data), UVM_MEDIUM)
        act_ap.write(pkt);
      end
    end
  endtask

  // A low pulse shorter than half a bit (44 clk) is a false start: o_data must not change
  task glitch_check;
    logic [7:0] d0;
    int unsigned n;
    forever begin
      @(negedge vif.rx_data);
      d0 = vif.o_data;
      n  = 0;
      while (vif.rx_data === 1'b0 && n < 44) begin
        @(posedge vif.clk);
        n++;
      end
      if (vif.rx_data === 1'b1) begin
        repeat (88) @(posedge vif.clk);
        if (vif.o_data !== d0)
          `uvm_error(get_name(), $sformatf("o_data changed after glitch: 0x%02x -> 0x%02x", d0, vif.o_data))
        else
          `uvm_info(get_name(), $sformatf("Glitch ignored by DUT, o_data unchanged (0x%02x)", d0), UVM_NONE)
      end
    end
  endtask

  task run_phase(uvm_phase phase);
    fork
      capture();
      glitch_check();
    join
  endtask

endclass
