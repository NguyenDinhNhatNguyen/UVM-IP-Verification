// Resets the DUT, then executes the operations: Wishbone register write or read, wait, reset,
// poll SR.TIP until it is 0 (or SR.IF until it is 1), wait for wb_inta_o.
class ic_driver extends uvm_driver #(ic_tlm);

  `uvm_component_utils(ic_driver)

  virtual i2c_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_op;
  int unsigned        poll_gap = 20;        // clocks between two polls of SR
  int unsigned        max_polls = 4000;
  int unsigned        max_irq_wait = 200000;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual i2c_if)::get(this, "", "I2C_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual i2c_if I2C_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    ic_tlm req;
    bit [7:0] rd;
    int unsigned n;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS op #%0d: %s", n_op, req.convert2string()), UVM_HIGH)
      case (req.op)
        OP_WRREG:    wb(1, req.adr, req.data, rd);
        OP_RDREG:    wb(0, req.adr, 0, rd);
        OP_WAIT:     repeat (req.wait_n) @(posedge vif.clk);
        OP_RESET:    begin clk_rst_vif.do_reset(req.wait_n); repeat (2) @(posedge vif.clk); end
        OP_POLL: begin
          n = 0;
          do begin
            wb(0, 3'd4, 0, rd);
            if (rd[1]) repeat (poll_gap) @(posedge vif.clk);
            n++;
          end while (rd[1] && n < max_polls);
          if (rd[1]) `uvm_error(get_name(), $sformatf("TIMEOUT: SR.TIP still 1 after %0d polls", n))
        end
        OP_POLL_IF: begin
          n = 0;
          do begin
            wb(0, 3'd4, 0, rd);
            if (!rd[0]) repeat (poll_gap) @(posedge vif.clk);
            n++;
          end while (!rd[0] && n < max_polls);
          if (!rd[0]) `uvm_error(get_name(), $sformatf("TIMEOUT: SR.IF still 0 after %0d polls", n))
        end
        OP_WAIT_IRQ: begin
          n = 0;
          while (vif.inta !== 1'b1 && n < max_irq_wait) begin @(posedge vif.clk); n++; end
          if (vif.inta !== 1'b1) `uvm_error(get_name(), $sformatf("TIMEOUT: wb_inta_o still 0 after %0d clocks", n))
        end
      endcase
      seq_item_port.item_done();
    end
  endtask

  // Wishbone classic cycle: strobe at clock k, the DUT answers with wb_ack_o at clock k+1, the access is sampled at k+2
  task wb(bit w, bit [2:0] a, bit [7:0] d, output bit [7:0] rd);
    @(posedge vif.clk);
    vif.adr <= a; vif.dat_i <= d; vif.we <= w; vif.stb <= 1; vif.cyc <= 1;
    @(posedge vif.clk);
    while (vif.ack !== 1'b1) @(posedge vif.clk);
    rd = vif.dat_o;
    vif.stb <= 0; vif.cyc <= 0; vif.we <= 0;
    @(posedge vif.clk);
  endtask

endclass
