// Samples the interface at every rising edge (values before the edge), starting after the first clocks so that
// rd_valid is known.
class rm_monitor extends uvm_monitor;

  `uvm_component_utils(rm_monitor)

  virtual ram_if vif;
  uvm_analysis_port #(rm_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual ram_if)::get(this, "", "RAM_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ram_if RAM_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    rm_cycle c;
    repeat (3) @(posedge vif.clk);
    forever begin
      @(posedge vif.clk);
      c = rm_cycle::type_id::create("c");
      c.wr_en = vif.wr_en;  c.wr_addr = vif.wr_addr;  c.wr_data = vif.wr_data;
      c.rd_en = vif.rd_en;  c.rd_addr = vif.rd_addr;
      c.rd_data = vif.rd_data;  c.rd_valid = vif.rd_valid;
      cyc_ap.write(c);
    end
  endtask

endclass
