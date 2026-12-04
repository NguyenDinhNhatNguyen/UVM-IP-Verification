// Resets the DUT, then drives push, pop and clr for one clock per item, and plays queued serial frames on rxd in the background.
class uf_driver extends uvm_driver #(uf_tlm);

  `uvm_component_utils(uf_driver)

  virtual uf_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_cyc, n_op;
  uvm_analysis_port #(uf_tlm) sent_ap;      // every good frame, written when it is queued
  uf_tlm                      rxq[$];

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sent_ap = new("sent_ap", this);
    if (!uvm_config_db #(virtual uf_if)::get(this, "", "UF_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual uf_if UF_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  localparam int unsigned DIV = 8;      // system clocks per bit, the DUT default

  task run_phase(uvm_phase phase);
    uf_tlm req;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    fork rx_thread(); join_none
    forever begin
      seq_item_port.get_next_item(req);
      if (req.reset) begin
        rxq.delete();
        clk_rst_vif.do_reset(2);
        n_cyc++;
        seq_item_port.item_done();
        continue;
      end
      @(posedge vif.clk);
      n_cyc++;
      if (req.push) n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS clock #%0d: %s", n_cyc, req.convert2string()), UVM_HIGH)
      vif.tx_push   <= req.push;
      vif.tx_din    <= req.din;
      vif.rx_pop    <= req.pop;
      vif.clr_flags <= req.clr;
      if (req.rxf) begin
        uf_tlm f = uf_tlm::type_id::create("f");
        f.rbyte = req.rbyte; f.rbad = req.rbad; f.rgap = req.rgap;
        rxq.push_back(f);
        if (!req.rbad) sent_ap.write(f);
      end
      seq_item_port.item_done();
    end
  endtask

  // serial frames on rxd, one after the other, in the background of the clock items
  task rx_thread();
    uf_tlm f;
    forever begin
      @(posedge vif.clk);
      if (rxq.size() > 0) begin
        f = rxq.pop_front();
        repeat (f.rgap * DIV) @(posedge vif.clk);
        vif.rxd <= 1'b0;                                   // start bit
        repeat (DIV) @(posedge vif.clk);
        for (int i = 0; i < 8; i++) begin
          vif.rxd <= f.rbyte[i];
          repeat (DIV) @(posedge vif.clk);
        end
        vif.rxd <= f.rbad ? 1'b0 : 1'b1;                   // stop bit
        repeat (DIV) @(posedge vif.clk);
        vif.rxd <= 1'b1;
      end
    end
  endtask

endclass
