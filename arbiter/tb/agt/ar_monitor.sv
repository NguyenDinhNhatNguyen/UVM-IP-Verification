// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class ar_monitor extends uvm_monitor;

  `uvm_component_utils(ar_monitor)

  virtual arb_if vif;
  uvm_analysis_port #(ar_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual arb_if)::get(this, "", "ARB_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual arb_if ARB_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    ar_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = ar_cycle::type_id::create("c");
        c.rst   = (vif.rst === 1'b1);
        c.req   = vif.req;
        c.grant = vif.grant;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
