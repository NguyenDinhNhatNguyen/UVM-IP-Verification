// Decodes the serial line like a UART receiver: finds the falling edge of the start bit, samples every bit
// in the middle of its bit time, checks start bit = 0 and stop bit = 1, and sends the byte to act_ap.
class utx_monitor extends uvm_monitor;

  `uvm_component_utils(utx_monitor)

  virtual utx_if  vif;
  utx_cfg         cfg;
  uvm_analysis_port #(utx_tlm) act_ap;
  int unsigned n_frame;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    act_ap = new("act_ap", this);
    if (!uvm_config_db #(virtual utx_if)::get(this, "", "UTX_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual utx_if UTX_VIF")
    if (!uvm_config_db #(utx_cfg)::get(this, "", "TB_CONFIG", cfg))
      `uvm_fatal(get_name(), "Could not retrieve TB_CONFIG")
  endfunction

  task run_phase(uvm_phase phase);
    utx_tlm      pkt;
    bit          prev = 1;
    bit [7:0]    d;
    int unsigned n = cfg.clks_per_bit;
    forever begin
      @(posedge vif.clk);
      if (prev === 1'b1 && vif.o_Tx_Serial === 1'b0) begin   // start bit begins
        n_frame++;
        repeat (n / 2) @(posedge vif.clk);                   // middle of the start bit
        if (vif.o_Tx_Serial !== 1'b0)
          `uvm_error(get_name(), $sformatf("frame #%0d: start bit is not 0", n_frame))
        for (int i = 0; i < 8; i++) begin
          repeat (n) @(posedge vif.clk);
          d[i] = vif.o_Tx_Serial;                            // LSB first
        end
        repeat (n) @(posedge vif.clk);
        if (vif.o_Tx_Serial !== 1'b1)
          `uvm_error(get_name(), $sformatf("frame #%0d: stop bit is not 1", n_frame))
        pkt = utx_tlm::type_id::create($sformatf("act_%0d", n_frame));
        pkt.data = d;
        `uvm_info(get_name(), $sformatf("CAPTURE actual frame #%0d: decoded byte 0x%02h", n_frame, d), UVM_NONE)
        act_ap.write(pkt);
      end
      prev = vif.o_Tx_Serial;
    end
  endtask

endclass
