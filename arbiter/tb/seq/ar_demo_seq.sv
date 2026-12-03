// Directed rotation, single and grouped requesters, held requests (starvation), then random density phases.
class ar_demo_seq extends uvm_sequence #(ar_tlm);

  `uvm_object_utils(ar_demo_seq)

  int unsigned num_rand = 300;

  function new(string name = "ar_demo_seq");
    super.new(name);
  endfunction

  task cyc(bit [3:0] r, int unsigned n = 1);
    repeat (n) begin
      ar_tlm t = ar_tlm::type_id::create("t");
      start_item(t);
      t.req = r;
      finish_item(t);
    end
  endtask

  task body;
    int unsigned dens[3] = '{20, 50, 80};   // percent chance of each req bit

    cyc(4'b0000, 3);
    // R1: all four request right after reset, the first grant goes to requester 0
    cyc(4'b1111, 20);
    cyc(4'b0000, 2);
    // R2: single requesters
    for (int i = 0; i < 4; i++) begin cyc(4'b1 << i, 1); cyc(4'b0000, 2); end
    // R3: every non-zero pattern held for 8 clocks (rotation among groups)
    for (int m = 1; m < 16; m++) begin cyc(m, 8); cyc(4'b0000, 2); end
    // R5: requests that drop after one clock
    for (int i = 0; i < 8; i++) begin cyc(4'b1111, 1); cyc(4'b0000, 1); end
    // R6: requester 0 and then requester 3 keep req high while the others change
    for (int who = 0; who < 4; who += 3)
      repeat (30) begin
        bit [3:0] r = $urandom;
        r[who] = 1'b1;
        cyc(r);
      end
    // R7: random request patterns in three density phases
    foreach (dens[ph])
      repeat (num_rand / 3) begin
        bit [3:0] r = 4'b0000;
        for (int b = 0; b < 4; b++) r[b] = ($urandom_range(99) < dens[ph]);
        cyc(r);
      end
    cyc(4'b0000, 6);
  endtask

endclass
