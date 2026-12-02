// Good frames mixed with false start glitches
class uart_err_test extends uart_demo_test;

  `uvm_component_utils(uart_err_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
    with_glitch = 1;
  endfunction

endclass
