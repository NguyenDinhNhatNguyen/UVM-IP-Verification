// Reference model of the round-robin choice. The grant seen at a clock was decided from req at the clock before,
// so the expected grant is computed at the end of every step. The wait counters check rule A7 independently.
class ar_sb extends uvm_scoreboard;

  `uvm_component_utils(ar_sb)

  uvm_analysis_imp #(ar_cycle, ar_sb) cyc_imp;

  bit [1:0]    last;
  bit [3:0]    exp_grant, last_req;
  bit [3:0]    last_grant_req;   // req that led to the grant of the next clock
  bit          started;
  int unsigned wait_cnt[4];
  int unsigned n_grant, n_match, n_mismatch, n_starve;

  // coverage variables
  bit [3:0]    c_req, c_grant;
  int unsigned c_nreq;

  covergroup cg_arb;
    cp_grant: coverpoint c_grant { bins g0 = {4'b0001}; bins g1 = {4'b0010}; bins g2 = {4'b0100}; bins g3 = {4'b1000}; }
    cp_nreq:  coverpoint c_nreq  { bins one = {1}; bins two = {2}; bins three = {3}; bins four = {4}; }
    cx_nreq_grant: cross cp_nreq, cp_grant;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_arb  = new;
  endfunction

  function void write(ar_cycle c);
    bit        found;
    bit [1:0]  sel, idx;

    if (c.rst) begin
      last = 3; exp_grant = 0; last_req = 0; started = 1;
      foreach (wait_cnt[i]) wait_cnt[i] = 0;
      return;
    end
    if (!started) return;

    if (c.req !== last_req) `uvm_info(get_name(), $sformatf("REQUEST req=%04b", c.req), UVM_NONE)
    last_req = c.req;

    // grant decided at the previous clock edge
    if (c.grant !== 4'b0000 || exp_grant !== 4'b0000) begin
      if (c.grant === exp_grant) begin
        `uvm_info(get_name(), $sformatf("GRANT: EXPECTED grant=%04b  ACTUAL grant=%04b  MATCHED", exp_grant, c.grant), UVM_NONE)
        n_match++;
      end else begin
        `uvm_error(get_name(), $sformatf("GRANT: EXPECTED grant=%04b  ACTUAL grant=%04b  MISMATCHED", exp_grant, c.grant))
        n_mismatch++;
      end
      if (c.grant !== 4'b0000) begin
        n_grant++;
        c_grant = c.grant;
        c_nreq  = $countones(last_grant_req);
        if (c_nreq >= 1) cg_arb.sample();
      end
    end

    // wait counters (A7): a requester that keeps req high and is not granted
    for (int i = 0; i < 4; i++) begin
      if (c.grant[i] || !c.req[i]) wait_cnt[i] = 0;
      else begin
        wait_cnt[i]++;
        if (wait_cnt[i] > 4) begin
          n_starve++;
          `uvm_error(get_name(), $sformatf("requester %0d waited more than 4 clocks with req high", i))
          wait_cnt[i] = 0;
        end
      end
    end

    // expected grant of the next clock from req of this clock
    found = 0; sel = 0;
    for (int k = 1; k <= 4; k++) begin
      idx = last + k;
      if (!found && c.req[idx]) begin found = 1; sel = idx; end
    end
    exp_grant = 4'b0000;
    last_grant_req = c.req;
    if (found) begin exp_grant[sel] = 1'b1; last = sel; end
  endfunction


  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: grants=%0d matched=%0d mismatched=%0d starvation_errors=%0d cg_arb=%0.1f%%",
              n_grant, n_match, n_mismatch, n_starve, cg_arb.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
