// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class cr_monitor extends uvm_monitor;

  `uvm_component_utils(cr_monitor)

  virtual crc_if vif;
  uvm_analysis_port #(cr_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual crc_if)::get(this, "", "CRC_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual crc_if CRC_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    cr_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = cr_cycle::type_id::create("c");
        c.rst       = (vif.rst === 1'b1);
        c.start     = vif.start;  c.valid = vif.in_valid;  c.data = vif.in_data;
        c.crc       = vif.crc;    c.crc_valid = vif.crc_valid;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
