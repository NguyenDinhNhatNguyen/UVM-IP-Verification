// Event based scoreboard: a queue of accepted words, every delivery is compared with the oldest one, in order.
// The delivery must be seen at the 4th destination edge after the accept edge (rule C4).
class ch_sb extends uvm_scoreboard;

  `uvm_component_utils(ch_sb)

  uvm_analysis_imp #(ch_evt, ch_sb) cyc_imp;

  typedef struct { bit [31:0] data; int unsigned edges; } acc_t;
  acc_t        q [$];
  int unsigned n_acc, n_del, n_ok, n_bad, n_lat_bad, n_spurious, n_overlap;

  // coverage variables
  int unsigned c_ratio;
  bit          c_wait;
  int unsigned c_dcls;          // 0 zero, 1 all ones, 2 other

  covergroup cg_ch;
    cp_ratio: coverpoint c_ratio { bins dst_much_faster = {0}; bins dst_faster = {1}; bins equal = {2}; bins dst_slower = {3}; bins dst_much_slower = {4}; }
    cp_wait:  coverpoint c_wait  { bins ready_first = {0}; bins waited = {1}; }
    cp_dcls:  coverpoint c_dcls  { bins zero = {0}; bins ones = {1}; bins other = {2}; }
    cx_rw: cross cp_ratio, cp_wait;
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_ch   = new;
  endfunction

  function void write(ch_evt e);
    acc_t a;
    if (!e.deliver) begin
      n_acc++;
      // the previous word may still wait for its dst_valid to be seen (it is set one destination edge before), but
      // the third destination edge after its accept must have happened
      if (q.size() > 1 || (q.size() == 1 && e.dst_edges < q[0].edges + 3)) begin
        n_overlap++;
        `uvm_error(get_name(), $sformatf("ACCEPT #%0d data=0x%08h: the previous word has not reached the destination (%0d in flight)", n_acc, e.data, q.size()))
      end
      a.data = e.data; a.edges = e.dst_edges;
      q.push_back(a);
      c_ratio = e.ratio_cls; c_wait = e.waited;
      c_dcls = (e.data == 0) ? 0 : (e.data == 32'hFFFFFFFF) ? 1 : 2;
      cg_ch.sample();
      `uvm_info(get_name(), $sformatf("ACCEPT  #%0d data=0x%08h ratio_class=%0d waited=%0b", n_acc, e.data, e.ratio_cls, e.waited), UVM_NONE)
    end else begin
      n_del++;
      if (q.size() == 0) begin
        n_spurious++;
        `uvm_error(get_name(), $sformatf("DELIVER #%0d data=0x%08h: no accepted word is pending", n_del, e.data))
        return;
      end
      a = q.pop_front();
      if (e.data === a.data) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("DELIVER #%0d: EXPECTED data=0x%08h  ACTUAL data=0x%08h  MATCHED", n_del, a.data, e.data), UVM_NONE)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("DELIVER #%0d: EXPECTED data=0x%08h  ACTUAL data=0x%08h  MISMATCHED", n_del, a.data, e.data))
      end
      if (e.dst_edges - a.edges != 4) begin
        n_lat_bad++;
        `uvm_error(get_name(), $sformatf("DELIVER #%0d: EXPECTED latency 4 destination edges  ACTUAL %0d  MISMATCHED", n_del, e.dst_edges - a.edges))
      end
    end
  endfunction

  function void check_phase(uvm_phase phase);
    if (q.size() != 0)
      `uvm_error(get_name(), $sformatf("%0d accepted word(s) were never delivered", q.size()))
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: accepted=%0d delivered=%0d matched=%0d mismatched=%0d latency_errors=%0d spurious=%0d overlaps=%0d cg_ch=%0.1f%%",
              n_acc, n_del, n_ok, n_bad, n_lat_bad, n_spurious, n_overlap, cg_ch.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
