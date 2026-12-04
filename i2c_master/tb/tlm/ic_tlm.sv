typedef enum {OP_WRREG, OP_RDREG, OP_WAIT, OP_RESET, OP_POLL, OP_POLL_IF, OP_WAIT_IRQ} ic_op_e;

// One operation of the driver: Wishbone register write or read, wait, reset, poll SR.TIP until it is 0,
// poll SR.IF until it is 1 (for a STOP only command, TIP does not rise), wait for wb_inta_o
class ic_tlm extends uvm_sequence_item;

  `uvm_object_utils(ic_tlm)

  ic_op_e      op;
  bit [2:0]    adr;
  bit [7:0]    data;
  int unsigned wait_n;

  function new(string name = "ic_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("op=%s adr=%0d data=0x%02h wait=%0d", op.name(), adr, data, wait_n);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class ic_cycle extends uvm_object;

  `uvm_object_utils(ic_cycle)

  bit         rst;
  bit         stb, cyc, we, ack, inta;
  bit [2:0]   adr;
  bit [7:0]   dat_i, dat_o;
  bit         scl, sda;

  function new(string name = "ic_cycle");
    super.new(name);
  endfunction

endclass

// One byte seen by the slave model: received (address or write data) or sent (read data)
class ic_slv_item extends uvm_object;

  `uvm_object_utils(ic_slv_item)

  bit       is_tx;      // 1: sent by the slave (read data)
  bit       is_addr;    // first byte after a START
  bit [7:0] data;
  bit       acked;      // slave drove ACK (receive) or master ACK seen (transmit)

  function new(string name = "ic_slv_item");
    super.new(name);
  endfunction

endclass
