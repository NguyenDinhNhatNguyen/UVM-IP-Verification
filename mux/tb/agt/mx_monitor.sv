// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle,
// because the DUT registers are unknown before the reset.
class mx_monitor extends uvm_monitor;

  `uvm_component_utils(mx_monitor)

  virtual mux_if vif;
  uvm_analysis_port #(mx_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual mux_if)::get(this, "", "MUX_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual mux_if MUX_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    mx_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = mx_cycle::type_id::create("c");
        c.rst      = (vif.rst === 1'b1);
        c.in_req   = vif.in_req;   c.in_chan = vif.in_chan;  c.in_data = vif.in_data;
        c.q_full   = vif.q_full;   c.valid   = vif.valid;    c.out_chan = vif.out_chan;
        c.out_data[0] = vif.out_data0;  c.out_data[1] = vif.out_data1;
        c.out_data[2] = vif.out_data2;  c.out_data[3] = vif.out_data3;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
