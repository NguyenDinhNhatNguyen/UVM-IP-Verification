// Inbound check: the word shifted into miso_pad_i by the slave model must be read back from Rx0..Rx3.
// Only the char_len low bits of Rx are valid.
class spi_in_sb extends uvm_scoreboard;

  `uvm_component_utils(spi_in_sb)

  uvm_tlm_analysis_fifo #(spi_tlm) in_fifo;

  int unsigned n_xfer, n_match, n_mismatch;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    in_fifo = new("in_fifo", this);
  endfunction

  task run_phase(uvm_phase phase);
    spi_tlm     r;
    bit [127:0] exp, act;
    forever begin
      in_fifo.get(r);
      n_xfer++;
      exp = r.miso & r.mask();
      act = r.rx   & r.mask();
      `uvm_info(get_name(), $sformatf("INBOUND xfer #%0d (%s)", r.id, r.convert2string()), UVM_NONE)
      `uvm_info(get_name(), $sformatf("INBOUND xfer #%0d: EXPECTED Rx=0x%032h  ACTUAL Rx=0x%032h", r.id, exp, act), UVM_NONE)
      if (exp == act) begin
        n_match++;
        `uvm_info(get_name(), $sformatf("INBOUND xfer #%0d: MATCHED", r.id), UVM_NONE)
      end else begin
        n_mismatch++;
        `uvm_error(get_name(), $sformatf("INBOUND xfer #%0d: MISMATCHED", r.id))
      end
    end
  endtask

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("INBOUND summary: transfers=%0d matched=%0d mismatched=%0d", n_xfer, n_match, n_mismatch), UVM_NONE)
  endfunction

endclass
