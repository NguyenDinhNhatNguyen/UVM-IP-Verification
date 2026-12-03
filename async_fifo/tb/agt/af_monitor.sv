// Samples the write domain at every rising edge of wr_clk and the read domain at every rising edge of rd_clk
// (values before the edge), after the reset is done.
class af_monitor extends uvm_monitor;

  `uvm_component_utils(af_monitor)

  virtual afifo_if vif;
  uvm_analysis_port #(af_ev) wr_ap;
  uvm_analysis_port #(af_ev) rd_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    wr_ap = new("wr_ap", this);
    rd_ap = new("rd_ap", this);
    if (!uvm_config_db #(virtual afifo_if)::get(this, "", "AFIFO_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual afifo_if AFIFO_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    fork
      begin
        af_ev e;
        forever begin
          @(posedge vif.wr_clk);
          if (vif.reset_done && vif.wr_rst_n === 1'b1) begin
            e = af_ev::type_id::create("wr_ev");
            e.attempt = vif.wr_en;  e.flag = vif.full;  e.data = vif.wr_data;
            wr_ap.write(e);
          end
        end
      end
      begin
        af_ev e;
        forever begin
          @(posedge vif.rd_clk);
          if (vif.reset_done && vif.rd_rst_n === 1'b1) begin
            e = af_ev::type_id::create("rd_ev");
            e.attempt = vif.rd_en;  e.flag = vif.empty;  e.data = vif.rd_data;
            rd_ap.write(e);
          end
        end
      end
    join
  endtask

endclass
