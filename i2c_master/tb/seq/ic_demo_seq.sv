// Directed tests for the rules of docs/spec.md, then random transfers.
// A command is: [TXR write], CR write, wait for the end (poll TIP or wait for wb_inta_o), RXR and SR reads, IACK.
class ic_demo_seq extends uvm_sequence #(ic_tlm);

  `uvm_object_utils(ic_demo_seq)

  localparam bit [2:0] PRERLO = 0, PRERHI = 1, CTR = 2, TXR = 3, RXR = 3, CR = 4, SR = 4, TXRD = 5, CRRD = 6, SLADR = 7;
  localparam bit [7:0] STA = 8'h80, STO = 8'h40, RD = 8'h20, WR = 8'h10, ACK = 8'h08, IACK = 8'h01;

  ic_cfg       cfg;
  int unsigned num_rand = 120;
  int unsigned cur_prer = 9;
  bit          use_irq;
  bit [7:0]    pat[8] = '{8'hA5, 8'h00, 8'hFF, 8'h5A, 8'h80, 8'h01, 8'h7F, 8'hC3};

  function new(string name = "ic_demo_seq");
    super.new(name);
  endfunction

  task op(ic_op_e o, bit [2:0] a = 0, bit [7:0] d = 0, int unsigned n = 0);
    ic_tlm req = ic_tlm::type_id::create("req");
    start_item(req);
    req.op = o; req.adr = a; req.data = d; req.wait_n = n;
    finish_item(req);
  endtask

  task wrreg(bit [2:0] a, bit [7:0] d);   op(OP_WRREG, a, d);   endtask
  task rdreg(bit [2:0] a);                op(OP_RDREG, a);      endtask
  task idle(int unsigned n);              op(OP_WAIT, 0, 0, n); endtask

  // core off, set the prescaler, core on
  task setup(int unsigned prer, bit ien);
    cur_prer = prer; use_irq = ien;
    wrreg(CTR, 8'h00);
    wrreg(PRERLO, prer[7:0]);
    wrreg(PRERHI, prer[15:8]);
    wrreg(CTR, 8'h80 | (ien ? 8'h40 : 8'h00));
  endtask

  // one command, with the checks after it
  task cmd(bit [7:0] bits, bit [7:0] txr = 0);
    if (bits & WR) wrreg(TXR, txr);
    wrreg(CR, bits);
    if (use_irq) op(OP_WAIT_IRQ);
    op((bits & (RD | WR)) ? OP_POLL : OP_POLL_IF);   // TIP does not rise for a STOP only command, wait for IF
    idle(3 * cur_prer + 30);          // let the core settle (Busy and IF are checked now)
    if (bits & RD) rdreg(RXR);
    rdreg(SR);
    rdreg(SR);                        // IF stays 1 until IACK
    wrreg(CR, IACK);
    idle(10);
    rdreg(SR);                        // IF is 0 now
  endtask

  function bit [7:0] pick(int i, bit rnd);
    return rnd ? 8'($urandom_range(255)) : pat[i % 8];
  endfunction

  function bit addr_nacked(bit [6:0] a);
    return cfg.no_slave || (a != cfg.slave_addr);
  endfunction

  // START + address, then stop if nobody answers. Returns 1 when the address was acknowledged.
  task send_addr(bit [6:0] a, bit r, ref bit ok);
    ok = !addr_nacked(a);
    if (!ok) begin
      if ($urandom_range(1)) cmd(STA | WR | STO, {a, r});
      else begin cmd(STA | WR, {a, r}); cmd(STO); end
    end
    else cmd(STA | WR, {a, r});
  endtask

  // write n bytes (stops after the first NACK of the slave)
  task wr_data(int n, bit rnd, bit stop_end);
    for (int i = 0; i < n; i++) begin
      bit last = (i == n - 1);
      bit nk   = cfg.nack_mask[i];
      cmd(WR | ((last && stop_end) || nk ? STO : 8'h00), pick(i, rnd));
      if (nk) break;
    end
  endtask

  task rd_data(int n);
    for (int i = 0; i < n; i++)
      cmd(RD | ((i == n - 1) ? (ACK | STO) : 8'h00));
  endtask

  task wr_xfer(bit [6:0] a, int n, bit rnd = 0);
    bit ok;
    send_addr(a, 1'b0, ok);
    if (ok) wr_data(n, rnd, 1);
  endtask

  task rd_xfer(bit [6:0] a, int n);
    bit ok;
    send_addr(a, 1'b1, ok);
    if (ok) rd_data(n);
  endtask

  // write n_w bytes, repeated START, read n_r bytes
  task wr_rd_xfer(bit [6:0] a, int n_w, int n_r, bit rnd = 0);
    bit ok;
    send_addr(a, 1'b0, ok);
    if (!ok) return;
    for (int i = 0; i < n_w; i++) begin
      cmd(WR | (cfg.nack_mask[i] ? STO : 8'h00), pick(i, rnd));
      if (cfg.nack_mask[i]) return;
    end
    cmd(STA | WR, {a, 1'b1});          // repeated START, no STOP before it
    rd_data(n_r);
  endtask

  task body;
    int unsigned prers[6] = '{3, 4, 5, 9, 15, 31};
    int unsigned k, p;

    idle(3);
    // R1: reset values
    for (int a = 0; a < 8; a++) rdreg(a);

    // R2: register read-back, reserved addresses have no effect
    wrreg(PRERLO, 8'h5A); wrreg(PRERHI, 8'hA5); rdreg(PRERLO); rdreg(PRERHI);
    wrreg(CTR, 8'h3F);    rdreg(CTR);
    wrreg(TXR, 8'hC3);    rdreg(TXRD);
    wrreg(TXRD, 8'h11);   wrreg(CRRD, 8'hFF);  wrreg(SLADR, 8'h55);
    rdreg(TXRD); rdreg(CTR); rdreg(SLADR);

    // R3: CR is ignored while EN = 0
    setup(9, 0);
    wrreg(CTR, 8'h00);
    wrreg(TXR, 8'h54);
    wrreg(CR, STA | WR | STO);
    idle(300);
    rdreg(SR);
    setup(9, 0);

    // R4: write transfers, 1 to 8 bytes, corner data
    wr_xfer(cfg.slave_addr, 1);
    wr_xfer(cfg.slave_addr, 2);
    wr_xfer(cfg.slave_addr, 3);
    wr_xfer(cfg.slave_addr, 5);
    wr_xfer(cfg.slave_addr, 8);

    // R5: read transfers
    cfg.rd_base = 8'h10; rd_xfer(cfg.slave_addr, 1);
    cfg.rd_base = 8'hFC; rd_xfer(cfg.slave_addr, 3);
    cfg.rd_base = 8'h80; rd_xfer(cfg.slave_addr, 6);

    // R6: write, repeated START, read
    cfg.rd_base = 8'h33; wr_rd_xfer(cfg.slave_addr, 1, 2);
    cfg.rd_base = 8'h70; wr_rd_xfer(cfg.slave_addr, 2, 4);

    // R7: nobody answers, or a wrong address
    cfg.no_slave = 1;
    wr_xfer(cfg.slave_addr, 2);
    rd_xfer(cfg.slave_addr, 2);
    cfg.no_slave = 0;
    wr_xfer(7'h15, 1);
    rd_xfer(7'h15, 1);

    // R8: the slave NACKs a data byte
    cfg.nack_mask = 16'h0002; wr_xfer(cfg.slave_addr, 4);
    cfg.nack_mask = 16'h0001; wr_xfer(cfg.slave_addr, 3);
    cfg.nack_mask = 16'h0004; wr_rd_xfer(cfg.slave_addr, 5, 2);
    cfg.nack_mask = 16'h0000;

    // R9: interrupts
    setup(9, 1);
    wr_xfer(cfg.slave_addr, 2);
    rd_xfer(cfg.slave_addr, 2);
    wr_rd_xfer(cfg.slave_addr, 1, 1);
    setup(9, 0);
    wr_xfer(cfg.slave_addr, 1);       // IF = 1 with IEN = 0: wb_inta_o stays 0

    // R10: clock stretching
    cfg.stretch_max = 4 * (cur_prer + 1); cfg.stretch_pct = 40;
    wr_xfer(cfg.slave_addr, 3);
    rd_xfer(cfg.slave_addr, 3);
    wr_rd_xfer(cfg.slave_addr, 2, 2);
    cfg.stretch_max = 0;

    // R11: prescaler sweep
    for (int i = 0; i < 6; i++) begin
      setup(prers[i], i % 2);
      wr_xfer(cfg.slave_addr, 2);
      cfg.rd_base = 8'(8'h20 + i); rd_xfer(cfg.slave_addr, 2);
    end
    setup(50, 0);
    wr_xfer(cfg.slave_addr, 1);

    // R12: reset after traffic, then everything is back to the reset values and the core works again
    op(OP_RESET, 0, 0, 3);
    for (int a = 0; a < 8; a++) rdreg(a);
    setup(9, 0);
    wr_xfer(cfg.slave_addr, 2);

    // R13: random transfers
    for (int t = 0; t < num_rand; t++) begin
      int unsigned kind, n_w, n_r;
      bit [6:0] a;
      if (t % 8 == 0) begin
        p = prers[$urandom_range(5)];
        setup(p, $urandom_range(1));
      end
      a = ($urandom_range(99) < 85) ? cfg.slave_addr : 7'($urandom_range(127));
      cfg.no_slave    = ($urandom_range(99) < 4);
      cfg.nack_mask   = ($urandom_range(99) < 15) ? 16'($urandom) : 16'h0;
      cfg.rd_base     = 8'($urandom);
      cfg.stretch_max = ($urandom_range(99) < 15) ? 3 * (cur_prer + 1) : 0;
      cfg.stretch_pct = 30;
      n_w  = $urandom_range(6, 1);
      n_r  = $urandom_range(6, 1);
      kind = $urandom_range(99);
      if      (kind < 40) wr_xfer(a, n_w, 1);
      else if (kind < 75) rd_xfer(a, n_r);
      else                wr_rd_xfer(a, n_w, n_r, 1);
    end
    cfg.stretch_max = 0; cfg.nack_mask = 0; cfg.no_slave = 0;
    idle(20);
  endtask

endclass
