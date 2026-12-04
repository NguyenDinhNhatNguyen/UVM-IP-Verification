// Resets the DUT, then plays the SPI master: cs_n, sclk and mosi are driven in system clock units.
class ss_driver extends uvm_driver #(ss_tlm);

  `uvm_component_utils(ss_driver)

  virtual ss_if       vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_op;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual ss_if)::get(this, "", "SS_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ss_if SS_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task clks(int unsigned n);
    repeat (n) @(posedge vif.clk);
  endtask

  task run_phase(uvm_phase phase);
    ss_tlm req;
    clks(3);
    clk_rst_vif.do_reset(5);
    clks(2);
    forever begin
      seq_item_port.get_next_item(req);
      n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS op #%0d: %s", n_op, req.convert2string()), UVM_HIGH)
      if (req.op == OP_IDLE) clks(req.idle_n);
      else                   frame(req);
      seq_item_port.item_done();
    end
  endtask

  // The master changes mosi one clock after the shift edge (clock to output delay), so a slave that samples on the
  // wrong edge reads the old bit.
  task frame(ss_tlm r);
    bit [7:0] b;
    bit       bit_v;
    // setup: mode, tx_data, idle level of sclk, then cs_n low
    @(posedge vif.clk);
    vif.cpol    <= r.cpol;
    vif.cpha    <= r.cpha;
    vif.tx_data <= r.tx;
    vif.sclk    <= r.cpol;
    vif.cs_n    <= 1'b1;
    clks(6);
    b = r.mosi[0];
    vif.mosi    <= (r.nbits > 0) ? b[7] : 1'b0;
    vif.cs_n    <= 1'b0;
    clks(10);                                           // wait for the slave to see cs_n, load tx_data, show the first bit
    for (int i = 0; i < r.nbits; i++) begin
      // leading edge
      vif.sclk <= !r.cpol;
      if (r.cpha) begin
        clks(1);
        b = r.mosi[i / 8]; bit_v = b[7 - (i % 8)];
        vif.mosi <= bit_v;
        clks(r.h - 1);
      end else clks(r.h);
      // trailing edge
      vif.sclk <= r.cpol;
      if (!r.cpha) begin
        clks(1);
        if (i + 1 < r.nbits) begin b = r.mosi[(i + 1) / 8]; vif.mosi <= b[7 - ((i + 1) % 8)]; end
        clks(r.h - 1);
      end else clks(r.h);
    end
    clks(8);
    vif.cs_n <= 1'b1;
    clks(10);
  endtask

endclass
