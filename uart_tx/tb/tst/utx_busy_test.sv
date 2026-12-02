// Same traffic as utx_demo_test, plus an extra i_Tx_DV pulse (with another byte) in the middle of some
// frames. The transmitter ignores i_Tx_DV outside its idle state, so no extra frame may appear.
class utx_busy_test extends utx_demo_test;

  `uvm_component_utils(utx_busy_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
    with_busy = 1;
  endfunction

endclass
