// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class ec_monitor extends uvm_monitor;

  `uvm_component_utils(ec_monitor)

  virtual ec_if vif;
  uvm_analysis_port #(ec_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual ec_if)::get(this, "", "EC_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ec_if EC_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    ec_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = ec_cycle::type_id::create("c");
        c.rst       = (vif.rst === 1'b1);
        c.in_valid  = vif.in_valid;  c.op = vif.op;  c.data = vif.data;  c.code = vif.code;
        c.out_valid = vif.out_valid; c.out_code = vif.out_code; c.out_data = vif.out_data;
        c.sec = vif.sec; c.ded = vif.ded; c.pos = vif.pos;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
