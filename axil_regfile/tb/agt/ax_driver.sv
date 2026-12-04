// Resets the DUT, then plays the AXI4-Lite master. Each channel has its own delay, so the address and the data can
// arrive in either order, and bready and rready can be early or late.
class ax_driver extends uvm_driver #(ax_tlm);

  `uvm_component_utils(ax_driver)

  virtual ax_if       vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual ax_if)::get(this, "", "AX_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ax_if AX_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task clks(int unsigned n);
    repeat (n) @(posedge vif.clk);
  endtask

  task run_phase(uvm_phase phase);
    ax_tlm req;
    clks(3);
    clk_rst_vif.do_reset(5);
    clks(2);
    forever begin
      seq_item_port.get_next_item(req);
      n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS op #%0d: %s", n_op, req.convert2string()), UVM_HIGH)
      case (req.op)
        OP_IDLE: clks(req.idle_n);
        OP_WR:   wr(req);
        OP_RD:   rd(req);
        OP_BOTH: fork wr(req); rd(req); join
      endcase
      clks(1);
      seq_item_port.item_done();
    end
  endtask

  task wr(ax_tlm r);
    fork
      begin  // write address
        clks(r.aw_delay);
        vif.awaddr <= r.waddr; vif.awvalid <= 1'b1;
        forever begin @(posedge vif.clk); if (vif.awready === 1'b1) break; end
        vif.awvalid <= 1'b0;
      end
      begin  // write data
        clks(r.w_delay);
        vif.wdata <= r.wdata; vif.wstrb <= r.wstrb; vif.wvalid <= 1'b1;
        forever begin @(posedge vif.clk); if (vif.wready === 1'b1) break; end
        vif.wvalid <= 1'b0;
      end
      begin  // write response
        if (r.b_early) vif.bready <= 1'b1;
        forever begin @(posedge vif.clk); if (vif.bvalid === 1'b1) break; end
        if (!r.b_early) begin
          clks(r.b_delay);
          vif.bready <= 1'b1;
          @(posedge vif.clk);
        end
        vif.bready <= 1'b0;
      end
    join
  endtask

  task rd(ax_tlm r);
    fork
      begin  // read address
        clks(r.ar_delay);
        vif.araddr <= r.raddr; vif.arvalid <= 1'b1;
        forever begin @(posedge vif.clk); if (vif.arready === 1'b1) break; end
        vif.arvalid <= 1'b0;
      end
      begin  // read data
        if (r.r_early) vif.rready <= 1'b1;
        forever begin @(posedge vif.clk); if (vif.rvalid === 1'b1) break; end
        if (!r.r_early) begin
          clks(r.r_delay);
          vif.rready <= 1'b1;
          @(posedge vif.clk);
        end
        vif.rready <= 1'b0;
      end
    join
  endtask

endclass
