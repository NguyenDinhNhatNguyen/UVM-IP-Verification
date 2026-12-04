// Stimulus for one clock: write of the ratio register (we, div). With reset = 1 the item is a reset of the DUT (2 clocks) instead.
class cd_tlm extends uvm_sequence_item;

  `uvm_object_utils(cd_tlm)

  bit          reset;
  bit          we;
  bit [7:0]    div;

  function new(string name = "cd_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return reset ? "reset" : $sformatf("we=%0b div=%0d", we, div);
  endfunction

endclass

// Values sampled at one clock edge (before the edge). pe = 1 for a rising edge, 0 for a falling edge.
class cd_cycle extends uvm_object;

  `uvm_object_utils(cd_cycle)

  bit          pe;
  bit          rst;
  bit          we;
  bit [7:0]    div;
  bit          out;

  function new(string name = "cd_cycle");
    super.new(name);
  endfunction

endclass
