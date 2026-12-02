// Reference model: a queue. At every clock the scoreboard checks the flags and count against the model
// (state before the clock edge), then applies the write and the read of that clock.
class sf_sb extends uvm_scoreboard;

  `uvm_component_utils(sf_sb)

  uvm_analysis_imp #(sf_cycle, sf_sb) cyc_imp;

  sf_cfg           cfg;
  bit [7:0]        q[$];
  bit              prev_ovf_exp, prev_unf_exp;
  int unsigned     n_wr, n_rd, n_rd_ok, n_rd_bad, n_flag_err, n_drop_wr, n_drop_rd;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(sf_cfg)::get(this, "", "TB_CONFIG", cfg))
      `uvm_fatal(get_name(), "Could not retrieve TB_CONFIG")
  endfunction

  function void flag_error(string msg);
    n_flag_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void write(sf_cycle c);
    int unsigned size = q.size();
    bit do_wr = c.wr_en && (size < cfg.depth);
    bit do_rd = c.rd_en && (size > 0);
    bit [7:0] exp;

    // flags and count before this clock edge
    if (c.count !== size)
      flag_error($sformatf("count: EXPECTED %0d ACTUAL %0d", size, c.count));
    if (c.full !== (size == cfg.depth))
      flag_error($sformatf("full: EXPECTED %0b ACTUAL %0b (model size %0d)", size == cfg.depth, c.full, size));
    if (c.empty !== (size == 0))
      flag_error($sformatf("empty: EXPECTED %0b ACTUAL %0b (model size %0d)", size == 0, c.empty, size));
    // overflow and underflow pulses follow the dropped access of the previous clock
    if (c.overflow !== prev_ovf_exp)
      flag_error($sformatf("overflow: EXPECTED %0b ACTUAL %0b", prev_ovf_exp, c.overflow));
    if (c.underflow !== prev_unf_exp)
      flag_error($sformatf("underflow: EXPECTED %0b ACTUAL %0b", prev_unf_exp, c.underflow));

    // read first: rd_data before the edge is the head of the queue
    if (do_rd) begin
      exp = q.pop_front();
      n_rd++;
      if (c.rd_data_known && c.rd_data === exp) begin
        n_rd_ok++;
        `uvm_info(get_name(), $sformatf("READ #%0d: EXPECTED data=0x%02h  ACTUAL data=0x%02h  MATCHED", n_rd, exp, c.rd_data), UVM_NONE)
      end else begin
        n_rd_bad++;
        `uvm_error(get_name(), $sformatf("READ #%0d: EXPECTED data=0x%02h  ACTUAL data=0x%02h  MISMATCHED", n_rd, exp, c.rd_data))
      end
    end
    if (do_wr) begin
      q.push_back(c.wr_data);
      n_wr++;
      `uvm_info(get_name(), $sformatf("WRITE #%0d: data=0x%02h stored, model level %0d", n_wr, c.wr_data, q.size()), UVM_NONE)
    end
    if (c.wr_en && size == cfg.depth) begin
      n_drop_wr++;
      `uvm_info(get_name(), $sformatf("WRITE DROPPED (FIFO full): data=0x%02h, overflow pulse expected next clock", c.wr_data), UVM_NONE)
    end
    if (c.rd_en && size == 0) begin
      n_drop_rd++;
      `uvm_info(get_name(), "READ IGNORED (FIFO empty): underflow pulse expected next clock", UVM_NONE)
    end
    prev_ovf_exp = c.wr_en && (size == cfg.depth);
    prev_unf_exp = c.rd_en && (size == 0);
  endfunction

  function void check_phase(uvm_phase phase);
    if (q.size() != 0)
      `uvm_info(get_name(), $sformatf("%0d words are still stored in the FIFO at the end of the test", q.size()), UVM_NONE)
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: writes=%0d reads=%0d read_matched=%0d read_mismatched=%0d dropped_writes=%0d ignored_reads=%0d flag_errors=%0d",
              n_wr, n_rd, n_rd_ok, n_rd_bad, n_drop_wr, n_drop_rd, n_flag_err), UVM_NONE)
  endfunction

endclass
