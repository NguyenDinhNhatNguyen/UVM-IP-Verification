// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class db_monitor extends uvm_monitor;

  `uvm_component_utils(db_monitor)

  virtual db_if vif;
  uvm_analysis_port #(db_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual db_if)::get(this, "", "DB_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual db_if DB_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    db_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = db_cycle::type_id::create("c");
        c.rst       = (vif.rst === 1'b1);
        c.din = vif.din;
        c.dout = vif.dout;  c.rise = vif.rise;  c.fall = vif.fall;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
