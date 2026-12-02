// UART transaction: one byte, idle gap before it, and an optional glitch (false start) item
class uart_tlm extends uvm_sequence_item;

  `uvm_object_utils(uart_tlm)

  rand bit [7:0]      data;
  rand int unsigned   idle_bits;   // idle bit times before the item
  rand int unsigned   glitch_len;  // low pulse length in clk, used when glitch = 1
  bit                 glitch;
  bit                 inject_err;  // flip data bits on the line, reference keeps data
  rand bit [7:0]      err_mask;

  constraint c_idle   { idle_bits dist {0 :/ 30, [1:3] :/ 40, [4:10] :/ 30}; }
  constraint c_glitch { glitch_len inside {[10:40]}; }
  constraint c_mask   { err_mask != 0; }

  function new(string name = "uart_tlm");
    super.new(name);
  endfunction

  function void do_copy(uvm_object rhs);
    uart_tlm t;
    super.do_copy(rhs);
    $cast(t, rhs);
    data       = t.data;
    idle_bits  = t.idle_bits;
    glitch_len = t.glitch_len;
    glitch     = t.glitch;
    inject_err = t.inject_err;
    err_mask   = t.err_mask;
  endfunction

  // Compare data only
  virtual function bit do_compare(uvm_object rhs, uvm_comparer comparer);
    uart_tlm t;
    do_compare = super.do_compare(rhs, comparer);
    $cast(t, rhs);
    do_compare &= comparer.compare_field_int("data", data, t.data, 8);
  endfunction

  function void do_print(uvm_printer printer);
    printer.print_field("data", data, 8);
    printer.print_field("idle_bits", idle_bits, 32);
  endfunction

  function string convert2string();
    return $sformatf("data=0x%02x idle_bits=%0d glitch=%0b glitch_len=%0d", data, idle_bits, glitch, glitch_len);
  endfunction

endclass
