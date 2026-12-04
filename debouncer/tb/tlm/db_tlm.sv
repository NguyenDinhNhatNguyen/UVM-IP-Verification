// Stimulus for one clock: the level of din. With reset = 1 the item is a reset of the DUT (2 clocks) instead.
class db_tlm extends uvm_sequence_item;

  `uvm_object_utils(db_tlm)

  bit          reset;
  bit          din;

  function new(string name = "db_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return reset ? "reset" : $sformatf("din=%0b", din);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class db_cycle extends uvm_object;

  `uvm_object_utils(db_cycle)

  bit          rst;
  bit          din;
  bit          dout, rise, fall;

  function new(string name = "db_cycle");
    super.new(name);
  endfunction

endclass
