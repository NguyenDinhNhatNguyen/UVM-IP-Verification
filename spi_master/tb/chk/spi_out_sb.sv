// Outbound check: the word written to Tx0..Tx3 must appear on mosi_pad_o.
// Reference = spi_tlm from the master driver, actual = bits captured by the slave monitor.
class spi_out_sb extends uvm_scoreboard;

  `uvm_component_utils(spi_out_sb)

  uvm_tlm_analysis_fifo #(spi_tlm)     ref_fifo;
  uvm_tlm_analysis_fifo #(spi_obs_tlm) act_fifo;

  int unsigned n_act, n_match, n_mismatch;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ref_fifo = new("ref_fifo", this);
    act_fifo = new("act_fifo", this);
  endfunction

  task run_phase(uvm_phase phase);
    spi_obs_tlm  obs;
    spi_tlm      r;
    bit          q[$];
    bit [127:0]  act, exp;
    int unsigned len;
    bit          ok;
    forever begin
      act_fifo.get(obs);
      n_act++;
      if (ref_fifo.is_empty()) begin
        `uvm_error(get_name(), "Transfer captured on the SPI pins but ref_fifo is empty")
        continue;
      end
      ref_fifo.get(r);
      len = r.char_len;
      // The slave samples on the edge opposite to the edge where mosi changes
      q   = r.tx_neg ? obs.pos_q : obs.neg_q;
      act = '0;
      for (int k = 0; k < q.size(); k++)
        if (k < len) begin
          if (r.lsb) act[k] = q[k];
          else       act[len-1-k] = q[k];
        end
      exp = r.tx & r.mask();
      ok  = (q.size() == len) && (act == exp) && (obs.ss_seen == ~r.ss);
      `uvm_info(get_name(), $sformatf("OUTBOUND xfer #%0d (%s)", r.id, r.convert2string()), UVM_NONE)
      `uvm_info(get_name(), $sformatf("OUTBOUND xfer #%0d: EXPECTED mosi=0x%032h  ACTUAL mosi=0x%032h  bits=%0d ss_seen=0x%02h",
                r.id, exp, act, q.size(), obs.ss_seen), UVM_NONE)
      if (ok) begin
        n_match++;
        `uvm_info(get_name(), $sformatf("OUTBOUND xfer #%0d: MATCHED", r.id), UVM_NONE)
      end else begin
        n_mismatch++;
        `uvm_error(get_name(), $sformatf("OUTBOUND xfer #%0d: MISMATCHED (expected bits=%0d, got bits=%0d, expected ss=0x%02h)",
                   r.id, len, q.size(), ~r.ss))
      end
    end
  endtask

  function void check_phase(uvm_phase phase);
    if (ref_fifo.size() != 0)
      `uvm_error(get_name(), $sformatf("ref_fifo not empty: %0d transfers started but not seen on the SPI pins", ref_fifo.size()))
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("OUTBOUND summary: transfers=%0d matched=%0d mismatched=%0d", n_act, n_match, n_mismatch), UVM_NONE)
  endfunction

endclass
