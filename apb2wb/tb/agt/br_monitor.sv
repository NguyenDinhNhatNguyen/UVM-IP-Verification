// Samples the interface at every rising edge (values before the edge). Starts with the first reset cycle.
class br_monitor extends uvm_monitor;

  `uvm_component_utils(br_monitor)

  virtual br_if vif;
  uvm_analysis_port #(br_cycle) cyc_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual br_if)::get(this, "", "BR_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual br_if BR_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    br_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = br_cycle::type_id::create("c");
        c.rst      = (vif.rst === 1'b1);
        c.paddr    = vif.PADDR;   c.psel    = vif.PSEL;     c.penable = vif.PENABLE;
        c.pwrite   = vif.PWRITE;  c.pwdata  = vif.PWDATA;   c.prdata  = vif.PRDATA;  c.pstrb = vif.PSTRB;
        c.pready   = vif.PREADY;  c.pslverr = vif.PSLVERR;
        c.wb_adr   = vif.wb_adr;  c.wb_dat_o = vif.wb_dat_o; c.wb_sel = vif.wb_sel;  c.wb_we = vif.wb_we;
        c.wb_cyc   = vif.wb_cyc;  c.wb_stb  = vif.wb_stb;   c.wb_ack = vif.wb_ack;  c.wb_err = vif.wb_err;
        c.wb_dat_i = vif.wb_dat_i;
        cyc_ap.write(c);
      end
    end
  endtask

endclass
