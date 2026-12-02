// Drives the APB slave port of the SPI master core. One spi_tlm = one SPI transfer:
// write Tx, DIVIDER, SS, CTRL (GO=0), CTRL (GO=1), poll GO_BSY, then read Rx (inbound).
class spi_driver extends uvm_driver #(spi_tlm);

  `uvm_component_utils(spi_driver)

  localparam bit [4:0] A_TX0 = 5'h00, A_CTRL = 5'h10, A_DIV = 5'h14, A_SS = 5'h18;

  virtual spi_if      vif;
  virtual clk_rst_if  clk_rst_vif;
  spi_cfg             cfg;

  uvm_analysis_port #(spi_tlm) out_ref_ap;  // expected mosi data, sent before GO
  uvm_analysis_port #(spi_tlm) slave_ap;    // what the slave model must shift into miso
  uvm_analysis_port #(spi_tlm) in_ap;       // transfer with Rx read back (inbound check)

  int unsigned n_xfer;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    out_ref_ap = new("out_ref_ap", this);
    slave_ap   = new("slave_ap", this);
    in_ap      = new("in_ap", this);
    if (!uvm_config_db #(virtual spi_if)::get(this, "", "SPI_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual spi_if SPI_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
    if (!uvm_config_db #(spi_cfg)::get(this, "", "TB_CONFIG", cfg))
      `uvm_fatal(get_name(), "Could not retrieve TB_CONFIG")
  endfunction

  task run_phase(uvm_phase phase);
    spi_tlm req;
    repeat (3) @(posedge vif.clk);    // let clk_rst_if finish its own initial block first
    clk_rst_vif.do_reset(5);          // DUT registers have no initial value, reset is needed
    repeat (3) @(posedge vif.clk);
    forever begin
      seq_item_port.get_next_item(req);
      do_xfer(req);
      seq_item_port.item_done();
    end
  endtask

  // APB write: setup phase, access phase, wait for PREADY
  task apb_write(input bit [4:0] addr, input bit [31:0] data);
    int unsigned n = 0;
    @(posedge vif.clk);
    vif.PADDR <= addr; vif.PWDATA <= data; vif.PWRITE <= 1; vif.PSEL <= 1; vif.PENABLE <= 0;
    @(posedge vif.clk);
    vif.PENABLE <= 1;
    do begin
      @(posedge vif.clk);
      if (++n > 20) `uvm_fatal(get_name(), "APB write: PREADY timeout")
    end while (vif.PREADY !== 1'b1);
    vif.PSEL <= 0; vif.PENABLE <= 0; vif.PWRITE <= 0;
  endtask

  task apb_read(input bit [4:0] addr, output bit [31:0] data);
    int unsigned n = 0;
    @(posedge vif.clk);
    vif.PADDR <= addr; vif.PWRITE <= 0; vif.PSEL <= 1; vif.PENABLE <= 0;
    @(posedge vif.clk);
    vif.PENABLE <= 1;
    do begin
      @(posedge vif.clk);
      if (++n > 20) `uvm_fatal(get_name(), "APB read: PREADY timeout")
    end while (vif.PREADY !== 1'b1);
    data = vif.PRDATA;
    vif.PSEL <= 0; vif.PENABLE <= 0;
  endtask

  task do_xfer(spi_tlm req);
    bit [31:0]   v;
    int unsigned t = 0;

    n_xfer++;
    req.id = n_xfer;
    `uvm_info(get_name(), $sformatf("STIMULUS xfer #%0d: %s", req.id, req.convert2string()), UVM_NONE)
    `uvm_info(get_name(), $sformatf("STIMULUS xfer #%0d: tx (expected mosi)=0x%032h  miso (slave model)=0x%032h",
              req.id, req.tx & req.mask(), req.miso & req.mask()), UVM_NONE)

    out_ref_ap.write(req);
    if (cfg.inbound_en) slave_ap.write(req);

    for (int j = 0; j < 4; j++)
      if (j * 32 < req.char_len) apb_write(5'(j * 4), req.tx[32*j +: 32]);
    apb_write(A_DIV, req.divider);
    apb_write(A_SS, {24'b0, req.ss});
    apb_write(A_CTRL, req.ctrl(0));  // configuration first, GO = 0
    apb_write(A_CTRL, req.ctrl(1));  // then start the transfer

    do begin
      apb_read(A_CTRL, v);
      if (++t > cfg.poll_timeout) `uvm_fatal(get_name(), $sformatf("xfer #%0d: GO_BSY never cleared", req.id))
    end while (v[8]);

    if (cfg.inbound_en) begin
      req.rx = '0;
      for (int j = 0; j < 4; j++)
        if (j * 32 < req.char_len) begin
          apb_read(5'(j * 4), v);
          req.rx[32*j +: 32] = v;
        end
      `uvm_info(get_name(), $sformatf("READ xfer #%0d: Rx=0x%032h", req.id, req.rx & req.mask()), UVM_NONE)
      in_ap.write(req);
    end
  endtask

endclass
