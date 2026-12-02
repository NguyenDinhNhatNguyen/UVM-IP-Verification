// Functional coverage of the bytes and the stimulus
class utx_cov extends uvm_component;

  `uvm_component_utils(utx_cov)

  uvm_analysis_imp #(utx_tlm, utx_cov) cov_imp;

  bit [7:0]    data;
  int unsigned gap;
  bit          spurious;

  covergroup tx_data;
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
      bins short = {[1:5]};
      bins long  = {[6:200]};
    }
  endgroup

  covergroup cg_busy;
    cp_spurious: coverpoint spurious { bins plain = {0}; bins extra_dv = {1}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cov_imp = new("cov_imp", this);
    tx_data = new;
    cg_busy = new;
  endfunction

  function void write(utx_tlm pkt);
    data = pkt.data; gap = pkt.idle_clks; spurious = pkt.spurious;
    tx_data.sample();
    cg_busy.sample();
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("tx_data=%0.1f%% cg_busy=%0.1f%%",
              tx_data.get_inst_coverage(), cg_busy.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
