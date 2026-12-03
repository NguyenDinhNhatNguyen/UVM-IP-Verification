// Stimulus for one clock: the operands and in_valid (in_valid = 0 is an idle clock with garbage operands)
class al_tlm extends uvm_sequence_item;

  `uvm_object_utils(al_tlm)

  bit         valid;
  bit [7:0]   a, b;
  bit [2:0]   op;

  function new(string name = "al_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("valid=%0b op=%0d a=0x%02h b=0x%02h", valid, op, a, b);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class al_cycle extends uvm_object;

  `uvm_object_utils(al_cycle)

  bit         rst;
  bit         in_valid;
  bit [7:0]   a, b;
  bit [2:0]   op;
  bit         out_valid;
  bit [7:0]   result;
  bit         zero, carry, ovf;

  function new(string name = "al_cycle");
    super.new(name);
  endfunction

endclass
