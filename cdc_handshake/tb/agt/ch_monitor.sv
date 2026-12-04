// Two loops, one per clock. The accept is seen at the source clock edge (values before the edge), the delivery at
// the destination clock edge. Both go to one analysis port. The monitor counts the destination edges.
class ch_monitor extends uvm_monitor;

  `uvm_component_utils(ch_monitor)

  virtual ch_if vif;
  uvm_analysis_port #(ch_evt) cyc_ap;
  int unsigned dst_edges;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap = new("cyc_ap", this);
    if (!uvm_config_db #(virtual ch_if)::get(this, "", "CH_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ch_if CH_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    wait (vif.reset_done);
    fork
      src_loop();
      dst_loop();
    join
  endtask

  task src_loop();
    ch_evt e;
    bit    waited = 0;
    real   r;
    forever begin
      @(posedge vif.src_clk);
      if (vif.src_valid === 1'b1 && vif.src_ready === 1'b0) waited = 1;
      if (vif.src_valid === 1'b1 && vif.src_ready === 1'b1) begin
        e = ch_evt::type_id::create("e");
        e.deliver = 0; e.data = vif.src_data; e.dst_edges = dst_edges; e.waited = waited;
        r = vif.dst_period / vif.src_period;
        e.ratio_cls = (r < 0.34) ? 0 : (r < 0.95) ? 1 : (r <= 1.05) ? 2 : (r <= 3.0) ? 3 : 4;
        cyc_ap.write(e);
        waited = 0;
      end
    end
  endtask

  task dst_loop();
    ch_evt e;
    forever begin
      @(posedge vif.dst_clk);
      dst_edges++;
      if (vif.dst_valid === 1'b1) begin
        e = ch_evt::type_id::create("e");
        e.deliver = 1; e.data = vif.dst_data; e.dst_edges = dst_edges;
        cyc_ap.write(e);
      end
    end
  endtask

endclass
