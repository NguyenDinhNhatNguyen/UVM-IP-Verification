// Stimulus for one clock: the operands and in_valid (in_valid = 0 is an idle clock with garbage operands)
class bs_tlm extends uvm_sequence_item;

  `uvm_object_utils(bs_tlm)

  bit          valid;
  bit [31:0]   data;
  bit [4:0]    amt;
  bit [1:0]    mode;

  function new(string name = "bs_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("valid=%0b mode=%0d amt=%0d data=0x%08h", valid, mode, amt, data);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class bs_cycle extends uvm_object;

  `uvm_object_utils(bs_cycle)

  bit          rst;
  bit          in_valid;
  bit [31:0]   data;
  bit [4:0]    amt;
  bit [1:0]    mode;
  bit          out_valid;
  bit [31:0]   result;
  bit          zero;

  function new(string name = "bs_cycle");
    super.new(name);
  endfunction

endclass
