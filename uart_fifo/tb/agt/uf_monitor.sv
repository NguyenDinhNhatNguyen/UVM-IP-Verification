// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class uf_monitor extends uvm_monitor;

  `uvm_component_utils(uf_monitor)

  virtual uf_if vif;
  uvm_analysis_port #(uf_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual uf_if)::get(this, "", "UF_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual uf_if UF_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    uf_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = uf_cycle::type_id::create("c");
        c.rst       = (vif.rst === 1'b1);
        c.push = vif.tx_push;  c.din = vif.tx_din;  c.pop = vif.rx_pop;  c.clr = vif.clr_flags;  c.rxd = vif.rxd;
        c.tx_full = vif.tx_full;  c.tx_empty = vif.tx_empty;  c.rx_full = vif.rx_full;  c.rx_empty = vif.rx_empty;
        c.tx_ovf = vif.tx_ovf;  c.rx_ovf = vif.rx_ovf;  c.ferr = vif.frame_err;  c.txd = vif.txd;
        c.rx_dout = vif.rx_dout;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
