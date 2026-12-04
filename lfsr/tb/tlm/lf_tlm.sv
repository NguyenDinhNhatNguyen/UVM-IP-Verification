// Stimulus for one clock: load, seed, en and taps. With reset = 1 the item is a reset of the DUT (2 clocks) instead.
class lf_tlm extends uvm_sequence_item;

  `uvm_object_utils(lf_tlm)

  bit          reset;
  bit          load, en;
  bit [15:0]   seed, taps;

  function new(string name = "lf_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return reset ? "reset" : $sformatf("load=%0b seed=0x%04h en=%0b taps=0x%04h", load, seed, en, taps);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class lf_cycle extends uvm_object;

  `uvm_object_utils(lf_cycle)

  bit          rst;
  bit          load, en;
  bit [15:0]   seed, taps;
  bit [15:0]   q;

  function new(string name = "lf_cycle");
    super.new(name);
  endfunction

endclass
