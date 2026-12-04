// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class lf_monitor extends uvm_monitor;

  `uvm_component_utils(lf_monitor)

  virtual lf_if vif;
  uvm_analysis_port #(lf_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual lf_if)::get(this, "", "LF_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual lf_if LF_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    lf_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = lf_cycle::type_id::create("c");
        c.rst       = (vif.rst === 1'b1);
        c.load = vif.load;  c.seed = vif.seed;  c.en = vif.en;  c.taps = vif.taps;
        c.q = vif.q;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
