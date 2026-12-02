// Slave model for the inbound path: shifts the miso word of each transfer onto miso_pad_i.
// The bit order follows CTRL.LSB. The bit is launched on the edge opposite to the edge where
// the DUT samples it (CTRL.Rx_NEG).
class spi_slave_driver extends uvm_component;

  `uvm_component_utils(spi_slave_driver)

  virtual spi_if vif;
  uvm_tlm_analysis_fifo #(spi_tlm) stim_fifo;  // filled by the master driver before GO

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    stim_fifo = new("stim_fifo", this);
    if (!uvm_config_db #(virtual spi_if)::get(this, "", "SPI_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual spi_if SPI_VIF")
  endfunction

  task drive_miso(spi_tlm t);
    int unsigned len = t.char_len;
    bit          b;
    for (int k = 0; k < len; k++) begin
      b = t.lsb ? t.miso[k] : t.miso[len-1-k];
      if (t.rx_neg) begin
        @(posedge vif.sclk_pad_o);                // DUT samples on the falling edge
        vif.miso_pad_i <= b;
      end else begin
        if (k > 0) @(negedge vif.sclk_pad_o);     // DUT samples on the rising edge
        vif.miso_pad_i <= b;                      // first bit is ready before the first rising edge
      end
    end
  endtask

  task run_phase(uvm_phase phase);
    spi_tlm t;
    forever begin
      stim_fifo.get(t);
      wait (^vif.ss_pad_o !== 1'bx && vif.ss_pad_o != 8'hFF);
      `uvm_info(get_name(), $sformatf("DRIVE miso xfer #%0d: 0x%032h (%s)", t.id, t.miso & t.mask(),
                t.lsb ? "LSB first" : "MSB first"), UVM_NONE)
      drive_miso(t);
      wait (vif.ss_pad_o === 8'hFF);
      vif.miso_pad_i <= 0;
    end
  endtask

endclass
