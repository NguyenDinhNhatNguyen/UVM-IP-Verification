// Two processes. The clock process samples rx_valid and rx_data at every rising edge of the system clock.
// The bus process decodes the SPI bus on its own (from cs_n, sclk, cpol, cpha, mosi, miso, without using the DUT
// registers) and writes one ss_byte per byte and one ss_frame_end per frame.
class ss_monitor extends uvm_monitor;

  `uvm_component_utils(ss_monitor)

  virtual ss_if vif;
  uvm_analysis_port #(ss_cycle)     cyc_ap;
  uvm_analysis_port #(ss_byte)      byte_ap;
  uvm_analysis_port #(ss_frame_end) fend_ap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cyc_ap  = new("cyc_ap", this);
    byte_ap = new("byte_ap", this);
    fend_ap = new("fend_ap", this);
    if (!uvm_config_db #(virtual ss_if)::get(this, "", "SS_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ss_if SS_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    fork
      clk_proc();
      bus_proc();
    join
  endtask

  task clk_proc();
    ss_cycle c;
    bit      seen_reset = 0;
    forever begin
      @(posedge vif.clk);
      if (vif.rst === 1'b1) seen_reset = 1;
      if (seen_reset) begin
        c = ss_cycle::type_id::create("c");
        c.rst      = (vif.rst === 1'b1);
        c.rx_valid = vif.rx_valid;
        c.rx_data  = vif.rx_data;
        cyc_ap.write(c);
      end
    end
  endtask

  task bus_proc();
    ss_byte      b;
    ss_frame_end f;
    bit [1:0]    mode;
    bit [7:0]    sh_mosi, sh_miso, tx;
    int unsigned nb, bytes;
    bit          lead, smp;
    forever begin
      @(negedge vif.cs_n);
      mode = {vif.cpol, vif.cpha};
      tx = vif.tx_data;
      nb = 0; bytes = 0;
      while (vif.cs_n === 1'b0) begin
        @(vif.sclk or vif.cs_n);
        if (vif.cs_n === 1'b0) begin
          lead = (vif.sclk === !vif.cpol);
          smp  = vif.cpha ? !lead : lead;
          if (smp) begin
            sh_mosi = {sh_mosi[6:0], vif.mosi};
            sh_miso = {sh_miso[6:0], vif.miso};
            nb++;
            if (nb % 8 == 0) begin
              b = ss_byte::type_id::create("b");
              b.mode = mode; b.mosi = sh_mosi; b.miso = sh_miso; b.exp_tx = tx; b.idx = bytes;
              bytes++;
              byte_ap.write(b);
            end
          end
        end
      end
      f = ss_frame_end::type_id::create("f");
      f.mode = mode; f.bits = nb;
      fend_ap.write(f);
    end
  endtask

endclass
