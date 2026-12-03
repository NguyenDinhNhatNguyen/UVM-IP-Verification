// Stimulus for one clock: write port and read port
class rm_tlm extends uvm_sequence_item;

  `uvm_object_utils(rm_tlm)

  bit         wr_en, rd_en;
  bit [4:0]   wr_addr, rd_addr;
  bit [7:0]   wr_data;

  function new(string name = "rm_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("wr_en=%0b wr_addr=%0d wr_data=0x%02h rd_en=%0b rd_addr=%0d", wr_en, wr_addr, wr_data, rd_en, rd_addr);
  endfunction

endclass

// Values sampled at one rising clock edge (before the edge)
class rm_cycle extends uvm_object;

  `uvm_object_utils(rm_cycle)

  bit         wr_en, rd_en;
  bit [4:0]   wr_addr, rd_addr;
  bit [7:0]   wr_data, rd_data;
  bit         rd_valid;

  function new(string name = "rm_cycle");
    super.new(name);
  endfunction

endclass
