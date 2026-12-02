class uart_sb #(type REQ = uvm_sequence_item) extends uvm_scoreboard;

  `uvm_component_param_utils(uart_sb #(REQ))

  uvm_tlm_analysis_fifo #(REQ) ref_ap_fifo;
  uvm_tlm_analysis_fifo #(REQ) act_ap_fifo;

  int unsigned n_act, n_match, n_mismatch, n_injected;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    ref_ap_fifo = new("ref_ap_fifo", this);
    act_ap_fifo = new("act_ap_fifo", this);
  endfunction

  task run_phase(uvm_phase phase);
    REQ ref_pkt, act_pkt;
    forever begin
      act_ap_fifo.get(act_pkt);
      n_act++;
      if (ref_ap_fifo.is_empty()) begin
        `uvm_error(get_name(), "Actual packet received but ref_ap_fifo is empty")
      end else begin
        ref_ap_fifo.get(ref_pkt);
        if (ref_pkt.inject_err) begin
          n_injected++;
          if (ref_pkt.compare(act_pkt)) begin
            n_match++;
            `uvm_error(get_name(), $sformatf("Injected error NOT detected, frame #%0d data=0x%02x", n_act, act_pkt.data))
          end else begin
            n_mismatch++;
            `uvm_warning(get_name(), $sformatf("Expected MISMATCH (injected) frame #%0d: ref=0x%02x act=0x%02x",
                         n_act, ref_pkt.data, act_pkt.data))
          end
        end else if (ref_pkt.compare(act_pkt)) begin
          n_match++;
          `uvm_info(get_name(), $sformatf("Matched data=0x%02x", act_pkt.data), UVM_MEDIUM)
        end else begin
          n_mismatch++;
          `uvm_error(get_name(), $sformatf("Mismatch ref=0x%02x act=0x%02x", ref_pkt.data, act_pkt.data))
        end
      end
    end
  endtask

  function void check_phase(uvm_phase phase);
    if (ref_ap_fifo.size() != 0)
      `uvm_error(get_name(), $sformatf("ref_ap_fifo not empty: %0d frames sent but not received", ref_ap_fifo.size()))
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("n_act=%0d matched=%0d mismatched=%0d injected=%0d", n_act, n_match, n_mismatch, n_injected), UVM_NONE)
  endfunction

endclass
