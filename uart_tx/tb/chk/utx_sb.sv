// Compares each byte sent to the transmitter (reference) with the byte decoded from o_Tx_Serial (actual).
// The extra i_Tx_DV pulse during a busy frame has no reference, so a frame decoded from it is an error.
class utx_sb extends uvm_scoreboard;

  `uvm_component_utils(utx_sb)

  uvm_tlm_analysis_fifo #(utx_tlm) ref_fifo;
  uvm_tlm_analysis_fifo #(utx_tlm) act_fifo;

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
    utx_tlm r, a;
    forever begin
      act_fifo.get(a);
      n_act++;
      if (ref_fifo.is_empty()) begin
        `uvm_error(get_name(), $sformatf("frame #%0d: decoded byte 0x%02h but no byte was sent (ref fifo empty)", n_act, a.data))
        continue;
      end
      ref_fifo.get(r);
      `uvm_info(get_name(), $sformatf("frame #%0d: EXPECTED byte=0x%02h  ACTUAL byte=0x%02h", n_act, r.data, a.data), UVM_NONE)
      if (r.data === a.data) begin
        n_match++;
        `uvm_info(get_name(), $sformatf("frame #%0d: MATCHED", n_act), UVM_NONE)
      end else begin
        n_mismatch++;
        `uvm_error(get_name(), $sformatf("frame #%0d: MISMATCHED", n_act))
      end
    end
  endtask

  function void check_phase(uvm_phase phase);
    if (ref_fifo.size() != 0)
      `uvm_error(get_name(), $sformatf("ref_fifo not empty: %0d bytes sent but not seen on o_Tx_Serial", ref_fifo.size()))
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: frames=%0d matched=%0d mismatched=%0d", n_act, n_match, n_mismatch), UVM_NONE)
  endfunction

endclass
