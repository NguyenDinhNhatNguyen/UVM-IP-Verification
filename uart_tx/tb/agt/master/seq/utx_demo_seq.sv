// 6 corner bytes first, then num_write random bytes. with_busy = 1 adds an extra i_Tx_DV pulse in the
// middle of every 3rd random frame; the transmitter must ignore it.
class utx_demo_seq extends uvm_sequence #(utx_tlm);

  `uvm_object_utils(utx_demo_seq)

  int unsigned num_write = 20;
  bit          with_busy = 0;

  function new(string name = "utx_demo_seq");
    super.new(name);
  endfunction

  task send(bit [7:0] d, bit use_d, bit sp);
    utx_tlm req = utx_tlm::type_id::create("req");
    start_item(req);
    assert(req.randomize());
    if (use_d) req.data = d;
    req.spurious = sp;
    finish_item(req);
  endtask

  task body;
    bit [7:0] corner[6] = '{8'h00, 8'hFF, 8'h55, 8'hAA, 8'h01, 8'h80};
    foreach (corner[i]) send(corner[i], 1, 0);
    for (int ii = 0; ii < num_write; ii++)
      send(0, 0, with_busy && ii % 3 == 1);
  endtask

endclass
