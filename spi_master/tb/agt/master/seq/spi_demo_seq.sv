// Directed transfers first (corner lengths x all lsb/tx_neg/rx_neg combinations),
// then num_xfer random transfers.
class spi_demo_seq extends uvm_sequence #(spi_tlm);

  `uvm_object_utils(spi_demo_seq)

  int unsigned num_xfer = 20;

  function new(string name = "spi_demo_seq");
    super.new(name);
  endfunction

  // len = 0 keeps the random length. sel < 0 keeps the random flags, else sel = {rx_neg,tx_neg,lsb}
  task send(int unsigned len, int sel);
    spi_tlm req = spi_tlm::type_id::create("req");
    start_item(req);
    assert(req.randomize());
    if (len != 0) req.char_len = len;
    if (sel >= 0) begin
      req.lsb    = sel[0];
      req.tx_neg = sel[1];
      req.rx_neg = sel[2];
    end
    finish_item(req);
  endtask

  task body;
    int unsigned lens[8] = '{8, 1, 32, 33, 64, 128, 7, 127};
    foreach (lens[i]) send(lens[i], i);
    repeat (num_xfer) send(0, -1);
  endtask

endclass
