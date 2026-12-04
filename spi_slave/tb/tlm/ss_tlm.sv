typedef enum {OP_FRAME, OP_IDLE} ss_op_e;

// One operation of the master model: a frame (cs_n low, nbits clocks on sclk, cs_n high) or idle clocks.
class ss_tlm extends uvm_sequence_item;

  `uvm_object_utils(ss_tlm)

  ss_op_e      op;
  bit          cpol, cpha;
  int unsigned h;            // half period of sclk in system clocks
  int unsigned nbits;        // bits clocked, a multiple of 8 for a complete frame
  bit [7:0]    tx;           // tx_data of the slave
  bit [7:0]    mosi[];       // data sent by the master, one entry per byte
  int unsigned idle_n;

  function new(string name = "ss_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    if (op == OP_IDLE) return $sformatf("idle %0d clocks", idle_n);
    return $sformatf("frame mode=%0d (cpol=%0b cpha=%0b) h=%0d nbits=%0d tx=0x%02h mosi bytes=%0d", {cpol, cpha}, cpol, cpha, h, nbits, tx, mosi.size());
  endfunction

endclass

// Values sampled at one rising edge of the system clock (before the edge)
class ss_cycle extends uvm_object;

  `uvm_object_utils(ss_cycle)

  bit          rst;
  bit          rx_valid;
  bit [7:0]    rx_data;

  function new(string name = "ss_cycle");
    super.new(name);
  endfunction

endclass

// One byte seen on the SPI bus by the monitor (decoded independently of the DUT)
class ss_byte extends uvm_object;

  `uvm_object_utils(ss_byte)

  bit [1:0]    mode;
  bit [7:0]    mosi, miso, exp_tx;
  int unsigned idx;          // byte number inside the frame, from 0

  function new(string name = "ss_byte");
    super.new(name);
  endfunction

endclass

// End of a frame: number of bits seen and whether cs_n went high in the middle of a byte
class ss_frame_end extends uvm_object;

  `uvm_object_utils(ss_frame_end)

  bit [1:0]    mode;
  int unsigned bits;

  function new(string name = "ss_frame_end");
    super.new(name);
  endfunction

endclass
