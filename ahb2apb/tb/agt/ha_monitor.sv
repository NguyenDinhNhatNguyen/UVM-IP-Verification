// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class ha_monitor extends uvm_monitor;

  `uvm_component_utils(ha_monitor)

  virtual ha_if vif;
  uvm_analysis_port #(ha_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual ha_if)::get(this, "", "HA_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ha_if HA_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    ha_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = ha_cycle::type_id::create("c");
        c.rst     = (vif.rst === 1'b1);
        c.hsel    = vif.HSEL;      c.haddr  = vif.HADDR;    c.htrans  = vif.HTRANS;  c.hwrite = vif.HWRITE;
        c.hwdata  = vif.HWDATA;    c.hrdata = vif.HRDATA;   c.hready  = vif.HREADY;  c.hresp  = vif.HRESP;
        c.paddr   = vif.PADDR;     c.psel   = vif.PSEL;     c.penable = vif.PENABLE; c.pwrite = vif.PWRITE;
        c.pwdata  = vif.PWDATA;    c.prdata = vif.PRDATA;   c.pready  = vif.PREADY;  c.pslverr = vif.PSLVERR;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
