// Stimulus for one clock: what to put on wr_en, wr_data and rd_en
class sf_tlm extends uvm_sequence_item;

  `uvm_object_utils(sf_tlm)

  bit        wr_en;
  bit        rd_en;
  bit [7:0]  wr_data;

  function new(string name = "sf_tlm");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf("wr_en=%0b rd_en=%0b wr_data=0x%02h", wr_en, rd_en, wr_data);
  endfunction

endclass

// What the monitor saw on the interface in one clock (values before the clock edge)
class sf_cycle extends uvm_object;

  `uvm_object_utils(sf_cycle)

  bit        wr_en, rd_en;
  bit [7:0]  wr_data, rd_data;
  bit        full, empty, overflow, underflow;
  int        count;
  bit        rd_data_known;

  function new(string name = "sf_cycle");
    super.new(name);
  endfunction

endclass
