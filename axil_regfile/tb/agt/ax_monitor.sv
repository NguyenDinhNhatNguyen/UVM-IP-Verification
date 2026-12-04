// Samples all AXI4-Lite signals at every rising edge (values before the edge). Starts with the first reset cycle.
class ax_monitor extends uvm_monitor;

  `uvm_component_utils(ax_monitor)

  virtual ax_if vif;
  uvm_analysis_port #(ax_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual ax_if)::get(this, "", "AX_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ax_if AX_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    ax_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = ax_cycle::type_id::create("c");
        c.rst     = (vif.rst === 1'b1);
        c.awaddr  = vif.awaddr;  c.awvalid = vif.awvalid;  c.awready = vif.awready;
        c.wdata   = vif.wdata;   c.wstrb   = vif.wstrb;    c.wvalid  = vif.wvalid;   c.wready = vif.wready;
        c.bresp   = vif.bresp;   c.bvalid  = vif.bvalid;   c.bready  = vif.bready;
        c.araddr  = vif.araddr;  c.arvalid = vif.arvalid;  c.arready = vif.arready;
        c.rdata   = vif.rdata;   c.rresp   = vif.rresp;    c.rvalid  = vif.rvalid;   c.rready = vif.rready;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
