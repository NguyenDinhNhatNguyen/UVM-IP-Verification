// Queue model of the FIFO, updated at the instants of the clock edges of both domains (events arrive in time order).
//   Q4: every accepted read returns the oldest accepted write.
//   Q5: the flags are conservative: full is 1 when the FIFO holds depth words, empty is 1 when it holds none.
//   Q6: a flag may stay wrong for at most flag_bound clocks of its own domain.
`uvm_analysis_imp_decl(_wr)
`uvm_analysis_imp_decl(_rd)

class af_sb extends uvm_scoreboard;

  `uvm_component_utils(af_sb)

  uvm_analysis_imp_wr #(af_ev, af_sb) wr_imp;
  uvm_analysis_imp_rd #(af_ev, af_sb) rd_imp;

  af_cfg           cfg;
  bit [7:0]        q[$];
  int unsigned     full_stuck, empty_stuck;
  int unsigned     n_wr, n_rd, n_ok, n_bad, n_drop_wr, n_ign_rd, n_flag_err, n_over, n_under, max_occ;

  // coverage variables
  int unsigned c_occ;
  bit [1:0]    c_event;     // 0 write accepted, 1 write dropped, 2 read accepted, 3 read ignored
  bit [1:0]    c_ratio;     // 0 write faster, 1 equal, 2 read faster

  covergroup cg_af;
    cp_occ: coverpoint c_occ { bins empty = {0}; bins low = {[1:5]}; bins mid = {[6:11]}; bins high = {[12:15]}; bins full = {16}; }
    cp_event: coverpoint c_event { bins wr_accept = {0}; bins wr_drop = {1}; bins rd_accept = {2}; bins rd_ignore = {3}; }
  endgroup

  covergroup cg_ratio;
    cp_ratio: coverpoint c_ratio { bins wr_faster = {0}; bins equal = {1}; bins rd_faster = {2}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    wr_imp  = new("wr_imp", this);
    rd_imp  = new("rd_imp", this);
    cg_af   = new;
    cg_ratio = new;
  endfunction

  function void build_phase(uvm_phase phase);
    real wp = 10.0, rp = 10.0;
    super.build_phase(phase);
    if (!uvm_config_db #(af_cfg)::get(this, "", "TB_CONFIG", cfg))
      `uvm_fatal(get_name(), "Could not retrieve TB_CONFIG")
    void'($value$plusargs("WR_PERIOD=%f", wp));
    void'($value$plusargs("RD_PERIOD=%f", rp));
    c_ratio = (wp < rp) ? 2'd0 : (wp == rp) ? 2'd1 : 2'd2;   // a shorter write period means the write side is faster
    cg_ratio.sample();
  endfunction

  function void flag_err(string msg);
    n_flag_err++;
    `uvm_error(get_name(), msg)
  endfunction

  // write domain event
  function void write_wr(af_ev e);
    int unsigned occ = q.size();
    if ($isunknown(e.flag)) return;
    if (occ >= cfg.depth && !e.flag)
      flag_err($sformatf("full is 0 but the FIFO holds %0d words (a write would overflow)", occ));
    if (e.attempt && !e.flag) begin
      if (occ >= cfg.depth) begin
        n_over++;
        `uvm_error(get_name(), $sformatf("OVERFLOW: write 0x%02h accepted into a full FIFO", e.data))
      end else begin
        q.push_back(e.data);
        n_wr++;
        if (q.size() > max_occ) max_occ = q.size();
        c_occ = occ; c_event = 0; cg_af.sample();
        `uvm_info(get_name(), $sformatf("WRITE #%0d: data=0x%02h accepted, FIFO holds %0d words", n_wr, e.data, q.size()), UVM_NONE)
      end
    end else if (e.attempt && e.flag) begin
      n_drop_wr++;
      c_occ = occ; c_event = 1; cg_af.sample();
      `uvm_info(get_name(), $sformatf("WRITE DROPPED (full): data=0x%02h, FIFO holds %0d words", e.data, occ), UVM_NONE)
    end
    // Q6: full must not stay high while the FIFO is not full
    if (e.flag && occ < cfg.depth) begin
      full_stuck++;
      if (full_stuck > cfg.flag_bound) begin
        flag_err($sformatf("full stayed high for more than %0d write clocks although the FIFO holds only %0d words", cfg.flag_bound, occ));
        full_stuck = 0;
      end
    end else full_stuck = 0;
  endfunction

  // read domain event
  function void write_rd(af_ev e);
    int unsigned occ = q.size();
    bit [7:0]    exp;
    if ($isunknown(e.flag)) return;
    if (occ == 0 && !e.flag)
      flag_err("empty is 0 but the FIFO holds no word (a read would underflow)");
    if (e.attempt && !e.flag) begin
      if (occ == 0) begin
        n_under++;
        `uvm_error(get_name(), "UNDERFLOW: read accepted from an empty FIFO")
      end else begin
        exp = q.pop_front();
        n_rd++;
        c_occ = occ; c_event = 2; cg_af.sample();
        if (e.data === exp) begin
          n_ok++;
          `uvm_info(get_name(), $sformatf("READ  #%0d: EXPECTED data=0x%02h  ACTUAL data=0x%02h  MATCHED", n_rd, exp, e.data), UVM_NONE)
        end else begin
          n_bad++;
          `uvm_error(get_name(), $sformatf("READ  #%0d: EXPECTED data=0x%02h  ACTUAL data=0x%02h  MISMATCHED", n_rd, exp, e.data))
        end
      end
    end else if (e.attempt && e.flag) begin
      n_ign_rd++;
      c_occ = occ; c_event = 3; cg_af.sample();
      `uvm_info(get_name(), $sformatf("READ IGNORED (empty), FIFO holds %0d words", occ), UVM_NONE)
    end
    // Q6: empty must not stay high while the FIFO holds words
    if (e.flag && occ > 0) begin
      empty_stuck++;
      if (empty_stuck > cfg.flag_bound) begin
        flag_err($sformatf("empty stayed high for more than %0d read clocks although the FIFO holds %0d words", cfg.flag_bound, occ));
        empty_stuck = 0;
      end
    end else empty_stuck = 0;
  endfunction

  function void check_phase(uvm_phase phase);
    if (q.size() != 0)
      `uvm_error(get_name(), $sformatf("%0d words are still in the FIFO at the end of the test", q.size()))
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: writes=%0d reads=%0d matched=%0d mismatched=%0d dropped_writes=%0d ignored_reads=%0d overflows=%0d underflows=%0d flag_errors=%0d max_words=%0d cg_af=%0.1f%%",
              n_wr, n_rd, n_ok, n_bad, n_drop_wr, n_ign_rd, n_over, n_under, n_flag_err, max_occ, cg_af.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
