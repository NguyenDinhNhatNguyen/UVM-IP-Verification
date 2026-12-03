// Phases of traffic for the write domain and the read domain. The phases differ so that the FIFO fills up, empties,
// and runs half full. A last phase of reads drains the FIFO.
class af_phase_seq extends uvm_sequence #(af_tlm);

  `uvm_object_utils(af_phase_seq)

  int unsigned cycles[$];
  int unsigned prob[$];

  function new(string name = "af_phase_seq");
    super.new(name);
  endfunction

  function void add(int unsigned c, int unsigned p);
    cycles.push_back(c);
    prob.push_back(p);
  endfunction

  task body;
    foreach (cycles[i]) begin
      af_tlm t = af_tlm::type_id::create("t");
      start_item(t);
      t.cycles = cycles[i];
      t.prob   = prob[i];
      finish_item(t);
    end
  endtask

endclass

class af_demo_seq;

  // write domain: fill, run half full, idle, burst, trickle
  static function af_phase_seq wr_phases();
    af_phase_seq s = af_phase_seq::type_id::create("wr_phases");
    s.add(60, 100);  s.add(80, 30);  s.add(20, 0);  s.add(100, 60);  s.add(60, 100);  s.add(60, 10);  s.add(40, 100);
    return s;
  endfunction

  // read domain: wait, empty it, trickle, burst
  static function af_phase_seq rd_phases();
    af_phase_seq s = af_phase_seq::type_id::create("rd_phases");
    s.add(40, 0);  s.add(60, 100);  s.add(80, 30);  s.add(40, 100);  s.add(100, 60);  s.add(30, 0);  s.add(60, 100);
    return s;
  endfunction

  static function af_phase_seq drain();
    af_phase_seq s = af_phase_seq::type_id::create("drain");
    s.add(150, 100);
    return s;
  endfunction

endclass
