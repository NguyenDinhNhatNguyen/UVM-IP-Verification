typedef enum {K_WR, K_RD, K_IDLE, K_BUSY, K_NOSEL} ha_kind_e;

// One item of the AHB master: a transfer (NONSEQ or SEQ), idle clocks, a BUSY clock, or a transfer addressed to
// another slave (HSEL = 0). dly and err are the plan for the APB slave (used only for K_WR and K_RD).
class ha_tlm extends uvm_sequence_item;

  `uvm_object_utils(ha_tlm)

  ha_kind_e    kind;
  bit          seq;          // 1: SEQ, 0: NONSEQ
  bit [7:0]    addr;
  bit [31:0]   data;
  int unsigned n;            // K_IDLE: number of clocks
  int unsigned dly;          // APB wait states
  bit          err;          // the APB slave answers with PSLVERR

  function new(string name = "ha_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("kind=%s %s addr=0x%02h data=0x%08h n=%0d dly=%0d err=%0b", kind.name(), seq ? "SEQ" : "NONSEQ", addr, data, n, dly, err);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class ha_cycle extends uvm_object;

  `uvm_object_utils(ha_cycle)

  bit          rst;
  bit          hsel;
  bit [7:0]    haddr;
  bit [1:0]    htrans;
  bit          hwrite;
  bit [31:0]   hwdata, hrdata;
  bit          hready, hresp;
  bit [7:0]    paddr;
  bit          psel, penable, pwrite;
  bit [31:0]   pwdata, prdata;
  bit          pready, pslverr;

  function new(string name = "ha_cycle");
    super.new(name);
  endfunction

endclass
