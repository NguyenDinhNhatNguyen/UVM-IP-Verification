// Stimulus for one clock: the operands and in_valid (in_valid = 0 is an idle clock with garbage operands)
class mu_tlm extends uvm_sequence_item;

  `uvm_object_utils(mu_tlm)

  bit                valid;
  bit signed [15:0]  a, b;

  function new(string name = "mu_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("valid=%0b a=%0d b=%0d", valid, a, b);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class mu_cycle extends uvm_object;

  `uvm_object_utils(mu_cycle)

  bit                rst;
  bit                in_valid;
  bit signed [15:0]  a, b;
  bit                out_valid;
  bit signed [31:0]  p;

  function new(string name = "mu_cycle");
    super.new(name);
  endfunction

endclass
