// A phase of traffic for one clock domain: for `cycles` clocks, assert the enable with probability `prob` percent
class af_tlm extends uvm_sequence_item;

  `uvm_object_utils(af_tlm)

  int unsigned cycles;
  int unsigned prob;

  function new(string name = "af_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("cycles=%0d prob=%0d%%", cycles, prob);
  endfunction

endclass

// Values sampled at one rising clock edge of one domain (before the edge).
// Write domain: attempt = wr_en, flag = full. Read domain: attempt = rd_en, flag = empty.
class af_ev extends uvm_object;

  `uvm_object_utils(af_ev)

  bit       attempt, flag;
  bit [7:0] data;

  function new(string name = "af_ev");
    super.new(name);
  endfunction

endclass
