// Resets the DUT, then plays the APB master (setup phase, access phase until PREADY) and a Wishbone slave model:
// a memory of 16 words at the addresses 0x00 to 0x3F, an ack after a planned delay, err for the addresses from 0x40 or
// when the plan says so. The plan of every access is also written to plan_ap for the scoreboard.
class br_driver extends uvm_driver #(br_tlm);

  `uvm_component_utils(br_driver)

  virtual br_if       vif;
  virtual clk_rst_if  clk_rst_vif;
  int unsigned        n_op;
  uvm_analysis_port #(br_tlm) plan_ap;
  br_tlm              plans[$];
  bit [31:0]          mem[16];

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    plan_ap = new("plan_ap", this);
    if (!uvm_config_db #(virtual br_if)::get(this, "", "BR_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual br_if BR_VIF")
    if (!uvm_config_db #(virtual clk_rst_if)::get(this, "", "CLK_RST_VIF", clk_rst_vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual clk_rst_if CLK_RST_VIF")
  endfunction

  task run_phase(uvm_phase phase);
    br_tlm req;
    foreach (mem[i]) mem[i] = 0;
    repeat (3) @(posedge vif.clk);
    clk_rst_vif.do_reset(5);
    repeat (2) @(posedge vif.clk);
    fork wb_slave(); join_none
    forever begin
      seq_item_port.get_next_item(req);
      n_op++;
      `uvm_info(get_name(), $sformatf("STIMULUS op #%0d: %s", n_op, req.convert2string()), UVM_HIGH)
      case (req.op)
        OP_WR, OP_RD: begin
          plans.push_back(req);
          plan_ap.write(req);
          apb(req);
        end
        OP_WAIT: repeat (req.wait_n) @(posedge vif.clk);
      endcase
      seq_item_port.item_done();
    end
  endtask

  // APB: setup phase, access phase until PREADY
  task apb(br_tlm r);
    @(posedge vif.clk);
    vif.PADDR   <= r.addr;
    vif.PWRITE  <= (r.op == OP_WR);
    vif.PWDATA  <= r.data;
    vif.PSTRB   <= r.strb;
    vif.PSEL    <= 1;
    vif.PENABLE <= 0;
    @(posedge vif.clk);
    vif.PENABLE <= 1;
    forever begin @(posedge vif.clk); if (vif.PREADY === 1'b1) break; end
    vif.PSEL    <= 0;
    vif.PENABLE <= 0;
  endtask

  // Wishbone slave: sees stb at an edge, answers after `delay` clocks. If stb is gone (timeout) at the edge of the ack,
  // nothing happens and the memory is not written.
  task wb_slave();
    br_tlm p;
    bit [31:0] d;
    forever begin
      @(posedge vif.clk);
      if (vif.wb_stb === 1'b1) begin
        if (plans.size() == 0) p = null; else p = plans.pop_front();
        if (p == null) begin p = br_tlm::type_id::create("p"); p.delay = 1; end
        // the plan of the access is matched in order, one per access
        begin
          bit gone = 0;
          bit [7:0] a = vif.wb_adr;
          bit       we = vif.wb_we;
          bit [31:0] dout = vif.wb_dat_o;
          bit [3:0]  sel = vif.wb_sel;
          for (int k = 1; k < p.delay; k++) begin
            @(posedge vif.clk);
            if (vif.wb_stb !== 1'b1) begin gone = 1; break; end
          end
          if (!gone) begin
            // visible to the bridge at the next edge
            vif.wb_dat_i <= we ? $urandom : ((a < 8'h40) ? mem[a[5:2]] : $urandom);
            if (p.serr || a >= 8'h40) vif.err_r <= 1'b1; else vif.ack_r <= 1'b1;
            @(posedge vif.clk);
            if (vif.wb_stb === 1'b1 && !(p.serr || a >= 8'h40) && we) begin
              d = mem[a[5:2]];
              for (int i = 0; i < 4; i++) if (sel[i]) d[8*i +: 8] = dout[8*i +: 8];
              mem[a[5:2]] = d;
            end
            vif.ack_r <= 1'b0; vif.err_r <= 1'b0; vif.wb_dat_i <= $urandom;
          end
          // wait for the end of the access phase before looking for the next stb
          while (vif.wb_stb === 1'b1) @(posedge vif.clk);
        end
      end
    end
  endtask

endclass
