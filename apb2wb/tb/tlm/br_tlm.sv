typedef enum {OP_WR, OP_RD, OP_WAIT} br_op_e;

// One operation of the driver: an APB write or read with a plan for the Wishbone slave (delay, error), or idle clocks
class br_tlm extends uvm_sequence_item;

  `uvm_object_utils(br_tlm)

  br_op_e      op;
  bit [7:0]    addr;
  bit [31:0]   data;
  bit [3:0]    strb;
  int unsigned delay;        // clocks from the first access clock to the ack seen by the bridge (1 = next clock)
  bit          serr;         // the slave answers with err instead of ack
  int unsigned wait_n;

  function new(string name = "br_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("op=%s addr=0x%02h data=0x%08h strb=0x%h delay=%0d serr=%0b wait=%0d", op.name(), addr, data, strb, delay, serr, wait_n);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class br_cycle extends uvm_object;

  `uvm_object_utils(br_cycle)

  bit          rst;
  bit [7:0]    paddr;
  bit          psel, penable, pwrite, pready, pslverr;
  bit [31:0]   pwdata, prdata;
  bit [3:0]    pstrb;
  bit [7:0]    wb_adr;
  bit [31:0]   wb_dat_o;
  bit [3:0]    wb_sel;
  bit          wb_we, wb_cyc, wb_stb, wb_ack, wb_err;
  bit [31:0]   wb_dat_i;

  function new(string name = "br_cycle");
    super.new(name);
  endfunction

endclass
