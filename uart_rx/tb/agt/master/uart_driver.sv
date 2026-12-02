class uart_driver #(type REQ = uvm_sequence_item, type RSP = uvm_sequence_item) extends uvm_driver #(REQ,RSP);

  `uvm_component_param_utils(uart_driver #(REQ,RSP))

  virtual uart_if vif;
  uart_cfg        cfg;
  uvm_analysis_port #(REQ) ref_ap;
  uvm_analysis_port #(REQ) cov_ap;  // every item, frames and glitches
  int unsigned n_frame;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ref_ap = new("ref_ap", this);
    cov_ap = new("cov_ap", this);
    if (!uvm_config_db #(virtual uart_if)::get(this, "", "UART_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual uart_if UART_VIF")
    if (!uvm_config_db #(uart_cfg)::get(this, "", "TB_CONFIG", cfg))
      `uvm_fatal(get_name(), "Could not retrieve TB_CONFIG")
  endfunction

  task run_phase(uvm_phase phase);
    REQ req;
    forever begin
      seq_item_port.get_next_item(req);
      send(req);
      seq_item_port.item_done();
    end
  endtask

  task drive_bit(bit b, int unsigned n);
    vif.rx_data <= b;
    repeat (n) @(posedge vif.clk);
  endtask

  task send(REQ req);
    cov_ap.write(req);
    drive_bit(1, req.idle_bits * cfg.clks_per_bit);
    if (req.glitch) begin
      `uvm_info(get_name(), $sformatf("INJECT ERROR: false start glitch %0d clk", req.glitch_len), UVM_NONE)
      drive_bit(0, req.glitch_len);
      drive_bit(1, cfg.clks_per_bit);  // let the DUT return to idle
    end else begin
      bit [7:0] line = req.inject_err ? req.data ^ req.err_mask : req.data;
      n_frame++;
      `uvm_info(get_name(), $sformatf("Send data=0x%02x idle_bits=%0d", req.data, req.idle_bits), UVM_MEDIUM)
      if (req.inject_err)
        `uvm_info(get_name(), $sformatf("INJECT ERROR frame #%0d: ref=0x%02x driven=0x%02x mask=0x%02x",
                  n_frame, req.data, line, req.err_mask), UVM_NONE)
      ref_ap.write(req);
      drive_bit(0, cfg.clks_per_bit);  // start bit
      for (int i = 0; i < 8; i++) drive_bit(line[i], cfg.clks_per_bit);  // LSB first
      drive_bit(1, cfg.clks_per_bit);  // stop bit
    end
  endtask

endclass
