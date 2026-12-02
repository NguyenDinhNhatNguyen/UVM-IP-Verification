// Functional coverage per clock: operation x level of the FIFO (DEPTH = 16), overflow and underflow pulses, data corners
class sf_cov extends uvm_component;

  `uvm_component_utils(sf_cov)

  uvm_analysis_imp #(sf_cycle, sf_cov) cov_imp;

  bit [1:0]    op;       // {rd_en, wr_en}
  int unsigned level;
  bit          ovf, unf;
  bit [7:0]    wdata;

  covergroup cg_fifo;
    cp_op: coverpoint op {
      bins idle    = {2'b00};
      bins wr_only = {2'b01};
      bins rd_only = {2'b10};
      bins both    = {2'b11};
    }
    cp_level: coverpoint level {
      bins empty = {0};
      bins low   = {[1:4]};
      bins mid   = {[5:11]};
      bins high  = {[12:15]};
      bins full  = {16};
    }
    cx_op_level: cross cp_op, cp_level;
    cp_overflow:  coverpoint ovf { bins hit = {1}; }
    cp_underflow: coverpoint unf { bins hit = {1}; }
    cp_wdata: coverpoint wdata {
      bins zero = {8'h00};
      bins ones = {8'hFF};
      bins low  = {[8'h01:8'h7F]};
      bins high = {[8'h80:8'hFE]};
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cov_imp = new("cov_imp", this);
    cg_fifo = new;
  endfunction

  function void write(sf_cycle c);
    op    = {c.rd_en, c.wr_en};
    level = c.count;
    ovf   = c.overflow;
    unf   = c.underflow;
    wdata = c.wr_data;
    cg_fifo.sample();
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("cg_fifo=%0.1f%%", cg_fifo.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
