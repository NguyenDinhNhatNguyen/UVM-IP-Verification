// Stimulus for one clock: start, dividend and divisor. With reset = 1 the item is a reset of the DUT (2 clocks) instead.
class dv_tlm extends uvm_sequence_item;

  `uvm_object_utils(dv_tlm)

  bit          reset;
  bit          start;
  bit [15:0]   a, b;

  function new(string name = "dv_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return reset ? "reset" : $sformatf("start=%0b dividend=%0d divisor=%0d", start, a, b);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class dv_cycle extends uvm_object;

  `uvm_object_utils(dv_cycle)

  bit          rst;
  bit          start;
  bit [15:0]   a, b;
  bit          busy, done, div0;
  bit [15:0]   q, r;

  function new(string name = "dv_cycle");
    super.new(name);
  endfunction

endclass
