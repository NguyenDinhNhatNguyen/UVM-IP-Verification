// Memory model. The read data seen at a clock belongs to the read of the clock before, and it is the content
// before the write of that clock (read first). Reads of never written addresses are not checked (rule S6).
class rm_sb extends uvm_scoreboard;

  `uvm_component_utils(rm_sb)

  uvm_analysis_imp #(rm_cycle, rm_sb) cyc_imp;

  bit [7:0]    mem[32];
  bit          known[32];
  bit          prev_rd_en, prev_known;
  bit [7:0]    prev_exp;
  bit [4:0]    prev_addr;
  int unsigned n_wr, n_rd, n_ok, n_bad, n_skip;

  // coverage variables
  bit [1:0]    c_op;       // {rd_en, wr_en}
  bit [4:0]    c_wa, c_ra;
  bit          c_same;
  bit [7:0]    c_data;

  covergroup cg_ram;
    cp_op: coverpoint c_op { bins idle = {2'b00}; bins wr_only = {2'b01}; bins rd_only = {2'b10}; bins both = {2'b11}; }
    cp_same_addr: coverpoint c_same { bins different = {0}; bins same = {1}; }
  endgroup

  // sampled on writes only
  covergroup cg_wr;
    cp_wr_addr: coverpoint c_wa { bins first = {0}; bins mid = {[1:30]}; bins last = {31}; }
    cp_data: coverpoint c_data { bins zero = {8'h00}; bins ones = {8'hFF}; bins mixed = default; }
  endgroup

  // sampled on reads only
  covergroup cg_rd;
    cp_rd_addr: coverpoint c_ra { bins first = {0}; bins mid = {[1:30]}; bins last = {31}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_ram  = new;
    cg_wr   = new;
    cg_rd   = new;
  endfunction

  function void write(rm_cycle c);
    // read result of the previous clock
    if (c.rd_valid !== prev_rd_en) begin
      `uvm_error(get_name(), $sformatf("rd_valid: EXPECTED %0b ACTUAL %0b", prev_rd_en, c.rd_valid))
    end else if (prev_rd_en) begin
      n_rd++;
      if (!prev_known) begin
        n_skip++;
        `uvm_info(get_name(), $sformatf("READ #%0d addr=%0d: address never written, data not checked", n_rd, prev_addr), UVM_NONE)
      end else if (c.rd_data === prev_exp) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("READ #%0d addr=%0d: EXPECTED data=0x%02h  ACTUAL data=0x%02h  MATCHED", n_rd, prev_addr, prev_exp, c.rd_data), UVM_NONE)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("READ #%0d addr=%0d: EXPECTED data=0x%02h  ACTUAL data=0x%02h  MISMATCHED", n_rd, prev_addr, prev_exp, c.rd_data))
      end
    end

    // this clock: the read sees the content before the write of the same clock
    prev_rd_en = c.rd_en;
    prev_addr  = c.rd_addr;
    prev_exp   = mem[c.rd_addr];
    prev_known = known[c.rd_addr];
    if (c.wr_en) begin
      n_wr++;
      `uvm_info(get_name(), $sformatf("WRITE #%0d addr=%0d data=0x%02h%s", n_wr, c.wr_addr, c.wr_data,
                (c.rd_en && c.rd_addr == c.wr_addr) ? " (same address is read in this clock, it returns the old data)" : ""), UVM_NONE)
      mem[c.wr_addr]   = c.wr_data;
      known[c.wr_addr] = 1;
    end

    c_op = {c.rd_en, c.wr_en}; c_wa = c.wr_addr; c_ra = c.rd_addr; c_data = c.wr_data;
    c_same = c.wr_en && c.rd_en && (c.wr_addr == c.rd_addr);
    cg_ram.sample();
    if (c.wr_en) cg_wr.sample();
    if (c.rd_en) cg_rd.sample();
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: writes=%0d reads=%0d matched=%0d mismatched=%0d unchecked=%0d cg_ram=%0.1f%% cg_wr=%0.1f%% cg_rd=%0.1f%%",
              n_wr, n_rd, n_ok, n_bad, n_skip, cg_ram.get_inst_coverage(), cg_wr.get_inst_coverage(), cg_rd.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
