// Resets the DUT, then plays two processes in the same clock loop:
//  - the AHB-Lite master: address phase and data phase pipelined, wait states from HREADY, and after the first clock of an
//    ERROR response the next address phase is cancelled (HTRANS = IDLE)
//  - the APB slave: a memory of 16 words at the addresses 0x00 to 0x3F, a planned number of wait states per transfer, an error
//    when the plan says so and for the addresses from 0x40
class ha_driver extends uvm_driver #(ha_tlm);

  `uvm_component_utils(ha_driver)

  virtual ha_if       vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_item, n_cancel;
  ha_tlm              plans[$];
  bit [31:0]          mem[16];

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db #(virtual ha_if)::get(this, "", "HA_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual ha_if HA_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    foreach (mem[i]) mem[i] = 0;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    fork
      apb_slave();
      ahb_master();
    join
  endtask

  // ---------------------------------------------------------------------------------------------------------------
  task ahb_master();
    ha_tlm       req, cur_a, cur_d, nxt;
    int unsigned idle_left = 0;
    bit          rdy, resp;
    forever begin
      @(posedge vif.clk);
      rdy  = (vif.HREADYOUT === 1'b1);
      resp = (vif.HRESP === 1'b1);
      if (resp && !rdy) begin
        // first clock of an ERROR response: cancel the address phase that waits
        if (cur_a != null && (cur_a.kind == K_WR || cur_a.kind == K_RD)) n_cancel++;
        cur_a = null;
        vif.HTRANS <= 2'b00; vif.HSEL <= 1'b0;
      end else if (rdy) begin
        // the address phase on the bus is accepted, it moves to the data phase
        cur_d = null;
        if (cur_a != null && (cur_a.kind == K_WR || cur_a.kind == K_RD)) begin
          cur_d = cur_a;
          plans.push_back(cur_d);
          if (cur_d.kind == K_WR) vif.HWDATA <= cur_d.data;
        end else if (cur_a != null && cur_a.kind == K_NOSEL) vif.HWDATA <= $urandom;   // data phase of another slave
        // next address phase
        cur_a = null;
        if (idle_left > 0) begin
          idle_left--;
          drive_idle();
        end else begin
          seq_item_port.try_next_item(req);
          if (req == null) drive_idle();
          else begin
            nxt = ha_tlm::type_id::create("nxt");
            nxt.kind = req.kind; nxt.seq = req.seq; nxt.addr = req.addr; nxt.data = req.data;
            nxt.n = req.n; nxt.dly = req.dly; nxt.err = req.err;
            seq_item_port.item_done();
            n_item++;
            `uvm_info(get_name(), $sformatf("STIMULUS item #%0d: %s", n_item, nxt.convert2string()), UVM_HIGH)
            case (nxt.kind)
              K_IDLE: begin idle_left = (nxt.n > 0) ? nxt.n - 1 : 0; drive_idle(); end
              K_BUSY: begin
                vif.HSEL <= 1'b1; vif.HTRANS <= 2'b01; vif.HADDR <= nxt.addr; vif.HWRITE <= $urandom;
              end
              default: begin
                cur_a = nxt;
                vif.HSEL    <= (nxt.kind != K_NOSEL);
                vif.HTRANS  <= nxt.seq ? 2'b11 : 2'b10;
                vif.HADDR   <= nxt.addr;
                vif.HWRITE  <= (nxt.kind == K_WR) || (nxt.kind == K_NOSEL && $urandom_range(1));
              end
            endcase
          end
        end
      end
    end
  endtask

  task drive_idle();
    vif.HTRANS <= 2'b00;
    vif.HSEL   <= $urandom_range(1);
    vif.HADDR  <= $urandom;
    vif.HWRITE <= $urandom;
  endtask

  // ---------------------------------------------------------------------------------------------------------------
  // APB slave. At the setup clock it takes the plan, answers in the access clock after `dly` wait states.
  task apb_slave();
    ha_tlm       p;
    int unsigned left = 0;
    bit          serr = 0;
    bit [7:0]    a;
    forever begin
      @(posedge vif.clk);
      if (vif.PSEL === 1'b1 && vif.PENABLE === 1'b0) begin
        // setup clock: decide the answer of the next clock
        if (plans.size() > 0) p = plans.pop_front(); else begin p = ha_tlm::type_id::create("p"); p.dly = 0; p.err = 0; end
        a    = vif.PADDR;
        serr = p.err || (a >= 8'h40);
        left = p.dly;
        vif.PREADY  <= (left == 0);
        vif.PSLVERR <= (left == 0) && serr;
        vif.PRDATA  <= (left == 0) ? ((a < 8'h40) ? mem[a[5:2]] : 32'h0) : $urandom;
      end else if (vif.PSEL === 1'b1 && vif.PENABLE === 1'b1) begin
        if (vif.PREADY === 1'b1) begin
          // the transfer completes at this edge
          if (vif.PWRITE === 1'b1 && !serr && vif.PADDR < 8'h40) mem[vif.PADDR[5:2]] = vif.PWDATA;
          vif.PREADY <= 1'b0; vif.PSLVERR <= 1'b0; vif.PRDATA <= $urandom;
        end else begin
          left--;
          a = vif.PADDR;
          vif.PREADY  <= (left == 0);
          vif.PSLVERR <= (left == 0) && serr;
          vif.PRDATA  <= (left == 0) ? ((a < 8'h40) ? mem[a[5:2]] : 32'h0) : $urandom;
        end
      end else begin
        vif.PREADY <= 1'b0; vif.PSLVERR <= 1'b0;
      end
    end
  endtask

endclass
