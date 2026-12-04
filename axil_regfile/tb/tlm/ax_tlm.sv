typedef enum {OP_WR, OP_RD, OP_BOTH, OP_IDLE} ax_op_e;

// One operation of the AXI4-Lite master: a write transaction, a read transaction, both at the same time
// (different registers), or idle clocks. The delays are in clocks.
class ax_tlm extends uvm_sequence_item;

  `uvm_object_utils(ax_tlm)

  ax_op_e      op;
  // write
  bit [7:0]    waddr;
  bit [31:0]   wdata;
  bit [3:0]    wstrb;
  int unsigned aw_delay, w_delay, b_delay;
  bit          b_early;        // bready is high before bvalid
  // read
  bit [7:0]    raddr;
  int unsigned ar_delay, r_delay;
  bit          r_early;
  int unsigned idle_n;

  function new(string name = "ax_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    case (op)
      OP_IDLE: return $sformatf("idle %0d clocks", idle_n);
      OP_WR:   return $sformatf("write addr=0x%02h data=0x%08h strb=0x%h aw_delay=%0d w_delay=%0d b_delay=%0d b_early=%0b", waddr, wdata, wstrb, aw_delay, w_delay, b_delay, b_early);
      OP_RD:   return $sformatf("read addr=0x%02h ar_delay=%0d r_delay=%0d r_early=%0b", raddr, ar_delay, r_delay, r_early);
      default: return $sformatf("write addr=0x%02h data=0x%08h strb=0x%h and read addr=0x%02h", waddr, wdata, wstrb, raddr);
    endcase
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class ax_cycle extends uvm_object;

  `uvm_object_utils(ax_cycle)

  bit          rst;
  bit [7:0]    awaddr;
  bit          awvalid, awready;
  bit [31:0]   wdata;
  bit [3:0]    wstrb;
  bit          wvalid, wready;
  bit [1:0]    bresp;
  bit          bvalid, bready;
  bit [7:0]    araddr;
  bit          arvalid, arready;
  bit [31:0]   rdata;
  bit [1:0]    rresp;
  bit          rvalid, rready;

  function new(string name = "ax_cycle");
    super.new(name);
  endfunction

endclass
