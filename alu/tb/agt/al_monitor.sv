// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class al_monitor extends uvm_monitor;

  `uvm_component_utils(al_monitor)

  virtual alu_if vif;
  uvm_analysis_port #(al_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual alu_if)::get(this, "", "ALU_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual alu_if ALU_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    al_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = al_cycle::type_id::create("c");
        c.rst       = (vif.rst === 1'b1);
        c.in_valid  = vif.in_valid;  c.a = vif.a;  c.b = vif.b;  c.op = vif.op;
        c.out_valid = vif.out_valid; c.result = vif.result;
        c.zero = vif.zero; c.carry = vif.carry; c.ovf = vif.ovf;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
