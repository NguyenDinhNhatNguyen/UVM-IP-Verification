// Reference model: a queue of accepted words. One step per clock (state before the clock edge):
//   q_full against the number of outstanding words (M3), output beats against the head word (M4, M5),
//   valid runs (M6, M7), then the request of this clock is accepted into the model.
// The functional coverage (cg_accept, cg_level) is also in this class because the model knows the level.
class mx_sb extends uvm_scoreboard;

  `uvm_component_utils(mx_sb)

  uvm_analysis_imp #(mx_cycle, mx_sb) cyc_imp;

  typedef struct {
    bit [1:0]  chan;
    bit [31:0] data;
  } entry_t;

  mx_cfg           cfg;
  entry_t          q[$];
  int              outstanding;
  int              beat, stall;
  bit [31:0]       got;
  bit [1:0]        cur_chan;
  bit              beat_bad;
  bit              started;
  int unsigned     n_acc, n_ent, n_ok, n_bad, n_flag_err, n_proto_err, since_acc;

  // coverage variables
  bit [1:0]    c_chan;
  bit [31:0]   c_data;
  int unsigned c_gap, c_level;

  covergroup cg_accept;
    cp_chan: coverpoint c_chan { bins ch[] = {[0:3]}; }
    cp_gap:  coverpoint c_gap  { bins zero = {0}; bins short = {[1:3]}; bins long = {[4:$]}; }
    cp_data: coverpoint c_data { bins zero = {32'h0}; bins ones = {32'hFFFFFFFF}; bins mixed = default; }
    cp_level_acc: coverpoint c_level { bins empty = {0}; bins low = {[1:2]}; bins mid = {[3:5]}; }
    cx_chan_level: cross cp_chan, cp_level_acc;
  endgroup

  covergroup cg_level;
    cp_level: coverpoint c_level { bins empty = {0}; bins low = {[1:2]}; bins mid = {[3:5]}; bins full = {6}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp   = new("cyc_imp", this);
    cg_accept = new;
    cg_level  = new;
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(mx_cfg)::get(this, "", "TB_CONFIG", cfg))
      `uvm_fatal(get_name(), "Could not retrieve TB_CONFIG")
  endfunction

  function void flag_err(string msg);
    n_flag_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void proto_err(string msg);
    n_proto_err++;
    `uvm_error(get_name(), msg)
  endfunction

  function void write(mx_cycle c);
    bit        exp_full, acc, done_now;
    entry_t    e, n;
    bit [7:0]  exp_byte, act_byte;

    if (c.rst) begin
      q.delete();
      outstanding = 0; beat = 0; stall = 0; since_acc = 0; started = 1;
      return;
    end
    if (!started) return;

    // M3
    exp_full = (outstanding >= cfg.depth);
    if (c.q_full !== exp_full)
      flag_err($sformatf("q_full: EXPECTED %0b ACTUAL %0b (outstanding words %0d)", exp_full, c.q_full, outstanding));
    c_level = outstanding;
    cg_level.sample();

    // output side: M4, M5, M6, M7
    done_now = 0;
    if (c.valid) begin
      stall = 0;
      if (q.size() == 0) begin
        proto_err("valid is high but no word is outstanding");
      end else begin
        e = q[0];
        if (beat == 0) begin got = 0; cur_chan = c.out_chan; beat_bad = 0; end
        exp_byte = e.data[31 - 8*beat -: 8];
        act_byte = c.out_data[c.out_chan];
        got[31 - 8*beat -: 8] = act_byte;
        if (c.out_chan !== e.chan || act_byte !== exp_byte) beat_bad = 1;
        for (int j = 0; j < 4; j++)
          if (j != c.out_chan && c.out_data[j] !== 8'h00) beat_bad = 1;
        beat++;
        if (beat == 4) begin
          n_ent++;
          if (!beat_bad && got === e.data && cur_chan === e.chan) begin
            n_ok++;
            `uvm_info(get_name(), $sformatf("ENTRY #%0d: EXPECTED chan=%0d data=0x%08h  ACTUAL chan=%0d data=0x%08h  MATCHED",
                      n_ent, e.chan, e.data, cur_chan, got), UVM_NONE)
          end else begin
            n_bad++;
            `uvm_error(get_name(), $sformatf("ENTRY #%0d: EXPECTED chan=%0d data=0x%08h  ACTUAL chan=%0d data=0x%08h  MISMATCHED",
                       n_ent, e.chan, e.data, cur_chan, got))
          end
          void'(q.pop_front());
          beat = 0;
          done_now = 1;
        end
      end
    end else begin
      if (beat != 0) begin
        proto_err($sformatf("valid fell after %0d beats, a word needs 4", beat));
        beat = 0;
      end
      if (q.size() > 0) begin
        stall++;
        if (stall > 4) begin
          proto_err("a word is outstanding but valid stayed low for more than 4 clocks");
          stall = 0;
        end
      end else stall = 0;
    end

    // input side: M2
    acc = c.in_req && (outstanding < cfg.depth);
    since_acc++;
    if (acc) begin
      n.chan = c.in_chan; n.data = c.in_data;
      q.push_back(n);
      n_acc++;
      `uvm_info(get_name(), $sformatf("QUEUED #%0d: chan=%0d data=0x%08h (outstanding words before: %0d)",
                n_acc, n.chan, n.data, outstanding), UVM_NONE)
      c_chan = n.chan; c_data = n.data; c_gap = since_acc - 1; c_level = outstanding;
      cg_accept.sample();
      since_acc = 0;
    end
    outstanding = outstanding + acc - done_now;
  endfunction

  function void check_phase(uvm_phase phase);
    if (q.size() != 0)
      `uvm_error(get_name(), $sformatf("%0d words were accepted but never came out", q.size()))
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: accepted=%0d entries=%0d matched=%0d mismatched=%0d flag_errors=%0d protocol_errors=%0d cg_accept=%0.1f%% cg_level=%0.1f%%",
              n_acc, n_ent, n_ok, n_bad, n_flag_err, n_proto_err, cg_accept.get_inst_coverage(), cg_level.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
