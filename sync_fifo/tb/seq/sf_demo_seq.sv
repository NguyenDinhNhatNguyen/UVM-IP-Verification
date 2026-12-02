// Directed part (fill, writes at full, drain, reads at empty, simultaneous traffic, wrap-around),
// then random clocks in three phases: write-heavy, read-heavy, balanced.
class sf_demo_seq extends uvm_sequence #(sf_tlm);

  `uvm_object_utils(sf_demo_seq)

  int unsigned depth    = 16;
  int unsigned num_rand = 300;

  function new(string name = "sf_demo_seq");
    super.new(name);
  endfunction

  // one clock of stimulus with a given write data
  task cycd(bit w, bit r, bit [7:0] d);
    sf_tlm req = sf_tlm::type_id::create("req");
    start_item(req);
    req.wr_en   = w;
    req.rd_en   = r;
    req.wr_data = d;
    finish_item(req);
  endtask

  // one clock of stimulus with random write data
  task cyc(bit w, bit r);
    cycd(w, r, $urandom);
  endtask

  task body;
    int unsigned wp[3] = '{70, 30, 50};   // write probability in percent
    int unsigned rp[3] = '{30, 70, 50};   // read probability in percent

    repeat (2) cyc(0, 0);
    // F2, F3: fill to full, the first two words are the data corners 00 and FF
    for (int i = 0; i < depth; i++)
      cycd(1, 0, i == 0 ? 8'h00 : (i == 1 ? 8'hFF : $urandom));
    // F4, F9: writes at full are dropped, also a write together with a read
    repeat (3) cyc(1, 0);
    cyc(1, 1);                       // write dropped, read accepted, count = depth - 1
    cyc(1, 0);                       // full again
    // F5: drain to empty
    repeat (depth) cyc(0, 1);
    // F6, F9: reads at empty are ignored, also a read together with a write
    repeat (3) cyc(0, 1);
    cyc(1, 1);                       // read ignored, write accepted, count = 1
    // F7, F11: simultaneous write and read at mid level, more than 2 x depth words in total
    repeat (depth / 2) cyc(1, 0);
    repeat (3 * depth) cyc(1, 1);
    // F10: random phases
    foreach (wp[ph])
      repeat (num_rand / 3) cyc($urandom_range(99) < wp[ph], $urandom_range(99) < rp[ph]);
    // drain what is left, then idle
    repeat (depth + 2) cyc(0, 1);
    repeat (2) cyc(0, 0);
  endtask

endclass
