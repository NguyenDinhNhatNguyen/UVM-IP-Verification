// Captures what the DUT sends on mosi_pad_o. Between ss_pad_o going low and high it samples
// mosi at every rising and at every falling edge of sclk_pad_o. The scoreboard picks the queue
// of the edge that really samples (opposite of the edge where Tx_NEG changes mosi).
class spi_slave_monitor extends uvm_monitor;

  `uvm_component_utils(spi_slave_monitor)

  virtual spi_if vif;
  uvm_analysis_port #(spi_obs_tlm) act_ap;
  int unsigned n_cap;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    act_ap = new("act_ap", this);
    if (!uvm_config_db #(virtual spi_if)::get(this, "", "SPI_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual spi_if SPI_VIF")
  endfunction

  function string bits2str(bit q[$]);
    string s = "";
    foreach (q[i]) s = {s, q[i] ? "1" : "0"};
    return s;
  endfunction

  task run_phase(uvm_phase phase);
    spi_obs_tlm obs;
    forever begin
      wait (^vif.ss_pad_o !== 1'bx && vif.ss_pad_o != 8'hFF);   // a slave is selected
      n_cap++;
      obs = spi_obs_tlm::type_id::create($sformatf("obs_%0d", n_cap));
      obs.ss_seen = vif.ss_pad_o;
      fork
        forever begin @(posedge vif.sclk_pad_o); obs.pos_q.push_back(vif.mosi_pad_o); end
        forever begin @(negedge vif.sclk_pad_o); obs.neg_q.push_back(vif.mosi_pad_o); end
        wait (vif.ss_pad_o === 8'hFF);                           // slave deselected
      join_any
      disable fork;
      if (obs.pos_q.size() == 0 && obs.neg_q.size() == 0) begin
        // ss is low while CTRL.ASS = 0 (manual select) after the SS register is written: not a transfer
        `uvm_info(get_name(), "ss_pad_o pulsed low without sclk (manual slave select), not a transfer", UVM_MEDIUM)
        n_cap--;
        continue;
      end
      `uvm_info(get_name(), $sformatf("CAPTURE actual xfer #%0d: ss=0x%02h sclk rising=%0d falling=%0d",
                n_cap, obs.ss_seen, obs.pos_q.size(), obs.neg_q.size()), UVM_NONE)
      `uvm_info(get_name(), $sformatf("CAPTURE actual xfer #%0d: mosi@rising=%s", n_cap, bits2str(obs.pos_q)), UVM_HIGH)
      `uvm_info(get_name(), $sformatf("CAPTURE actual xfer #%0d: mosi@falling=%s", n_cap, bits2str(obs.neg_q)), UVM_HIGH)
      act_ap.write(obs);
    end
  endtask

endclass
