// Samples the interface at every rising and falling edge (values before the edge). Starts with the first reset cycle.
class cd_monitor extends uvm_monitor;

  `uvm_component_utils(cd_monitor)

  virtual cd_if vif;
  uvm_analysis_port #(cd_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual cd_if)::get(this, "", "CD_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual cd_if CD_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    cd_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(vif.clk);                       // both edges: the output of an odd ratio changes on the falling edge too
      if (vif.clk === 1'b1 && vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = cd_cycle::type_id::create("c");
        c.pe        = (vif.clk === 1'b1);
        c.rst       = (vif.rst === 1'b1);
        c.we = vif.cfg_we;  c.div = vif.cfg_div;
        c.out = vif.clk_out;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
