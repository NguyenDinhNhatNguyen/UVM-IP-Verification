// Functional coverage. Samples every item the driver sends (frames and glitches).
class uart_cov #(type REQ = uvm_sequence_item) extends uvm_component;

  `uvm_component_param_utils(uart_cov #(REQ))

  uvm_analysis_imp #(REQ, uart_cov #(REQ)) cov_imp;

  bit [7:0]    data;
  int unsigned gap;
  int unsigned glitch_len;

  covergroup rx_data;
    cp_data: coverpoint data {
      bins zero  = {8'h00};
      bins ones  = {8'hFF};
      bins alt55 = {8'h55};
      bins altAA = {8'hAA};
      bins lsb   = {8'h01};
      bins msb   = {8'h80};
      bins low   = {[8'h02:8'h3F]};
      bins mid   = {[8'h40:8'hBF]};
      bins high  = {[8'hC0:8'hFE]};
    }
    cp_bit0: coverpoint data[0] { bins b0 = {0}; bins b1 = {1}; }
    cp_bit1: coverpoint data[1] { bins b0 = {0}; bins b1 = {1}; }
    cp_bit2: coverpoint data[2] { bins b0 = {0}; bins b1 = {1}; }
    cp_bit3: coverpoint data[3] { bins b0 = {0}; bins b1 = {1}; }
    cp_bit4: coverpoint data[4] { bins b0 = {0}; bins b1 = {1}; }
    cp_bit5: coverpoint data[5] { bins b0 = {0}; bins b1 = {1}; }
    cp_bit6: coverpoint data[6] { bins b0 = {0}; bins b1 = {1}; }
    cp_bit7: coverpoint data[7] { bins b0 = {0}; bins b1 = {1}; }
    cp_gap: coverpoint gap {
      bins zero  = {0};
      bins short = {[1:3]};
      bins long  = {[4:10]};
    }
  endgroup

  covergroup cg_err;
    cp_glitch_len: coverpoint glitch_len {
      bins short = {[10:20]};
      bins long  = {[21:40]};
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cov_imp = new("cov_imp", this);
    rx_data = new;  // covergroups must be created in new
    cg_err  = new;
  endfunction

  function void write(REQ pkt);
    if (pkt.glitch) begin
      glitch_len = pkt.glitch_len;
      cg_err.sample();
    end else begin
      data = pkt.data;
      gap  = pkt.idle_bits;
      rx_data.sample();
    end
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("rx_data=%0.1f%% cg_err=%0.1f%%",
              rx_data.get_inst_coverage(), cg_err.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
