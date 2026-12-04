// Checker of the SPI slave. The monitor decodes every byte on the bus (mosi, miso, expected tx_data) without using the
// DUT registers. The scoreboard compares the miso byte with tx_data, and the rx_data of every rx_valid pulse with the
// mosi byte on the bus, within 6 system clocks of the sample edge of the last bit.
`uvm_analysis_imp_decl(_byte)
`uvm_analysis_imp_decl(_fend)

class ss_sb extends uvm_scoreboard;

  `uvm_component_utils(ss_sb)

  localparam int unsigned MAX_LAT = 6;

  uvm_analysis_imp #(ss_cycle, ss_sb)            cyc_imp;
  uvm_analysis_imp_byte #(ss_byte, ss_sb)        byte_imp;
  uvm_analysis_imp_fend #(ss_frame_end, ss_sb)   fend_imp;

  typedef struct { bit [7:0] rx; int unsigned t, idx; } pend_t;
  pend_t       q[$];
  int unsigned n_clk, n_byte, n_miso_ok, n_miso_bad, n_rx_ok, n_rx_bad, n_lat_bad, n_extra, n_missing, n_frames, n_abort;
  int unsigned lat_max;

  // coverage variables
  bit [1:0]    c_mode, c_vm, c_vt;
  bit          c_later;
  bit [1:0]    c_abort;

  function bit [1:0] cls(bit [7:0] v);
    return (v == 8'h00) ? 2'd0 : (v == 8'hFF) ? 2'd1 : 2'd2;
  endfunction

  covergroup cg_byte;
    cp_mode: coverpoint c_mode { bins mode[] = {[0:3]}; }
    cp_pos:  coverpoint c_later { bins first = {0}; bins later = {1}; }
    cx: cross cp_mode, cp_pos;
  endgroup

  covergroup cg_val;
    cp_m: coverpoint c_vm { bins zero = {0}; bins ones = {1}; bins other = {2}; }
    cp_t: coverpoint c_vt { bins zero = {0}; bins ones = {1}; bins other = {2}; }
    cx: cross cp_m, cp_t;
  endgroup

  covergroup cg_abort;
    cp_mode: coverpoint c_mode { bins mode[] = {[0:3]}; }
    cp_bits: coverpoint c_abort { bins one_bit = {0}; bins two_to_seven = {1}; bins after_a_byte = {2}; }
    cx: cross cp_mode, cp_bits;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp  = new("cyc_imp", this);
    byte_imp = new("byte_imp", this);
    fend_imp = new("fend_imp", this);
    cg_byte  = new;
    cg_val   = new;
    cg_abort = new;
  endfunction

  // bus decoder: one byte
  function void write_byte(ss_byte b);
    pend_t e;
    n_byte++;
    if (b.miso === b.exp_tx) begin
      n_miso_ok++;
      `uvm_info(get_name(), $sformatf("MISO  mode=%0d byte #%0d: EXPECTED tx_data=0x%02h ACTUAL miso byte=0x%02h MATCHED", b.mode, b.idx, b.exp_tx, b.miso), UVM_NONE)
    end else begin
      n_miso_bad++;
      `uvm_error(get_name(), $sformatf("MISO  mode=%0d byte #%0d: EXPECTED tx_data=0x%02h ACTUAL miso byte=0x%02h MISMATCHED", b.mode, b.idx, b.exp_tx, b.miso))
    end
    e.rx = b.mosi; e.t = n_clk; e.idx = b.idx;
    q.push_back(e);
    c_mode = b.mode; c_later = (b.idx > 0); cg_byte.sample();
    c_vm = cls(b.mosi); c_vt = cls(b.exp_tx); cg_val.sample();
  endfunction

  function void write_fend(ss_frame_end f);
    n_frames++;
    if (f.bits % 8 != 0 || f.bits == 0) begin
      if (f.bits != 0) begin
        n_abort++;
        c_mode = f.mode; c_abort = (f.bits == 1) ? 2'd0 : (f.bits < 8) ? 2'd1 : 2'd2; cg_abort.sample();
        `uvm_info(get_name(), $sformatf("FRAME mode=%0d aborted after %0d bits: no rx_valid expected for the last partial byte", f.mode, f.bits), UVM_NONE)
      end
    end
  endfunction

  // system clock samples
  function void write(ss_cycle c);
    pend_t e;
    if (c.rst) begin q.delete(); return; end
    n_clk++;
    if (c.rx_valid) begin
      if (q.size() == 0) begin
        n_extra++;
        `uvm_error(get_name(), $sformatf("RX: rx_valid with rx_data=0x%02h but no complete byte on the bus  MISMATCHED", c.rx_data))
      end else begin
        e = q.pop_front();
        if (c.rx_data === e.rx) begin
          n_rx_ok++;
          `uvm_info(get_name(), $sformatf("RX    byte #%0d: EXPECTED rx_data=0x%02h (mosi on the bus) ACTUAL rx_data=0x%02h MATCHED, %0d clocks after the last sample edge", e.idx, e.rx, c.rx_data, n_clk - e.t), UVM_NONE)
        end else begin
          n_rx_bad++;
          `uvm_error(get_name(), $sformatf("RX    byte #%0d: EXPECTED rx_data=0x%02h (mosi on the bus) ACTUAL rx_data=0x%02h MISMATCHED", e.idx, e.rx, c.rx_data))
        end
        if (n_clk - e.t > lat_max) lat_max = n_clk - e.t;
        if (n_clk - e.t > MAX_LAT) begin
          n_lat_bad++;
          `uvm_error(get_name(), $sformatf("RX    byte #%0d: rx_valid came %0d clocks after the last sample edge, limit %0d  MISMATCHED", e.idx, n_clk - e.t, MAX_LAT))
        end
      end
    end else if (q.size() > 0 && n_clk - q[0].t > MAX_LAT + 2) begin
      n_missing++;
      `uvm_error(get_name(), $sformatf("RX    byte #%0d: no rx_valid within %0d clocks  MISMATCHED", q[0].idx, MAX_LAT))
      void'(q.pop_front());
    end
  endfunction

  function void report_phase(uvm_phase phase);
    if (q.size() > 0) `uvm_error(get_name(), $sformatf("%0d bytes on the bus never got an rx_valid", q.size()))
    `uvm_info(get_name(), $sformatf("summary: frames=%0d bytes=%0d aborted=%0d miso_ok=%0d miso_bad=%0d rx_ok=%0d rx_bad=%0d extra_rx_valid=%0d missing_rx_valid=%0d late_rx_valid=%0d max_latency=%0d cg_byte=%0.1f%% cg_val=%0.1f%% cg_abort=%0.1f%%",
              n_frames, n_byte, n_abort, n_miso_ok, n_miso_bad, n_rx_ok, n_rx_bad, n_extra, n_missing, n_lat_bad, lat_max,
              cg_byte.get_inst_coverage(), cg_val.get_inst_coverage(), cg_abort.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
