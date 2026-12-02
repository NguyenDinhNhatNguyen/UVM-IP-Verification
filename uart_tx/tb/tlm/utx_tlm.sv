// One byte to send through the transmitter.
class utx_tlm extends uvm_sequence_item;

  `uvm_object_utils(utx_tlm)

  rand bit [7:0]    data;
  rand int unsigned idle_clks;      // clocks to wait after the transmitter is idle before i_Tx_DV
  bit               spurious;       // 1: send a second i_Tx_DV pulse in the middle of the frame
  rand bit [7:0]    spurious_data;  // byte on i_Tx_Byte during that pulse (must be ignored)
  rand int unsigned spurious_at;    // clocks after the first i_Tx_DV

  constraint c_idle { idle_clks dist {0 :/ 30, [1:5] :/ 40, [6:200] :/ 30}; }
  constraint c_sp   { spurious_at inside {[5:860]}; }  // a frame lasts 870 clocks

  function new(string name = "utx_tlm");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    utx_tlm t;
    super.do_copy(rhs);
    $cast(t, rhs);
    data = t.data; idle_clks = t.idle_clks; spurious = t.spurious;
    spurious_data = t.spurious_data; spurious_at = t.spurious_at;
  endfunction

  function string convert2string();
    return $sformatf("data=0x%02h idle_clks=%0d spurious=%0b", data, idle_clks, spurious);
  endfunction

endclass
