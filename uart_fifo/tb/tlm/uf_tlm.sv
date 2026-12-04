// Stimulus for one clock: tx_push/tx_din, rx_pop, clr_flags, and optionally a serial frame queued for rxd.
// With reset = 1 the item is a reset of the DUT (2 clocks) instead.
class uf_tlm extends uvm_sequence_item;

  `uvm_object_utils(uf_tlm)

  bit          reset;
  bit          push, pop, clr;
  bit [7:0]    din;
  bit          rxf;          // queue a frame on rxd
  bit [7:0]    rbyte;
  bit          rbad;         // stop bit 0 (framing error)
  int unsigned rgap;         // idle bit times before the start bit

  function new(string name = "uf_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return reset ? "reset" : $sformatf("push=%0b din=0x%02h pop=%0b clr=%0b rxf=%0b rbyte=0x%02h rbad=%0b rgap=%0d", push, din, pop, clr, rxf, rbyte, rbad, rgap);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class uf_cycle extends uvm_object;

  `uvm_object_utils(uf_cycle)

  bit          rst;
  bit          push, pop, clr, rxd;
  bit [7:0]    din;
  bit          tx_full, tx_empty, rx_full, rx_empty, tx_ovf, rx_ovf, ferr, txd;
  bit [7:0]    rx_dout;

  function new(string name = "uf_cycle");
    super.new(name);
  endfunction

endclass
