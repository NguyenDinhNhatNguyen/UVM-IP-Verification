// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class ic_monitor extends uvm_monitor;

  `uvm_component_utils(ic_monitor)

  virtual i2c_if vif;
  uvm_analysis_port #(ic_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual i2c_if)::get(this, "", "I2C_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual i2c_if I2C_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    ic_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = ic_cycle::type_id::create("c");
        c.rst   = (vif.rst === 1'b1);
        c.stb   = (vif.stb === 1'b1);   c.cyc  = (vif.cyc === 1'b1);   c.we   = (vif.we === 1'b1);
        c.ack   = (vif.ack === 1'b1);   c.inta = (vif.inta === 1'b1);
        c.adr   = vif.adr;              c.dat_i = vif.dat_i;           c.dat_o = vif.dat_o;
        c.scl   = (vif.scl === 1'b1);   c.sda  = (vif.sda === 1'b1);
        cyc_ap.write(c);
      end
    end
  endtask

endclass
