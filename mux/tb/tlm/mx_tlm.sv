// One request for the mux
class mx_tlm extends uvm_sequence_item;

  `uvm_object_utils(mx_tlm)

  rand bit [1:0]    chan;
  rand bit [31:0]   data;
  rand int unsigned idle_clks;   // clocks with in_req low before this request

  constraint c_idle { idle_clks dist {0 :/ 50, [1:3] :/ 30, [4:12] :/ 20}; }

  function new(string name = "mx_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("chan=%0d data=0x%08h idle_clks=%0d", chan, data, idle_clks);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class mx_cycle extends uvm_object;

  `uvm_object_utils(mx_cycle)

  bit          rst;
  bit          in_req;
  bit [1:0]    in_chan;
  bit [31:0]   in_data;
  bit          q_full, valid;
  bit [1:0]    out_chan;
  bit [7:0]    out_data[4];

  function new(string name = "mx_cycle");
    super.new(name);
  endfunction

endclass
