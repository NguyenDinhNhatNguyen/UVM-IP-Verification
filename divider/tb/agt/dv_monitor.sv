// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class dv_monitor extends uvm_monitor;

  `uvm_component_utils(dv_monitor)

  virtual dv_if vif;
  uvm_analysis_port #(dv_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual dv_if)::get(this, "", "DV_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual dv_if DV_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    dv_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = dv_cycle::type_id::create("c");
        c.rst       = (vif.rst === 1'b1);
        c.start = vif.start;  c.a = vif.dividend;  c.b = vif.divisor;
        c.busy = vif.busy;  c.done = vif.done;  c.div0 = vif.div0;  c.q = vif.quotient;  c.r = vif.remainder;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
