// I2C slave model on the open-drain bus. Event driven on SCL and SDA.
// It receives the address byte and the write data (ACK or NACK as configured in ic_cfg), sends read data
// (rd_base + n) and may stretch the clock. Every byte it handles is sent to the scoreboard.
class ic_slave extends uvm_component;

  `uvm_component_utils(ic_slave)

  typedef enum {S_IDLE, S_ADDR, S_WDATA, S_RDATA, S_WAIT} st_e;

  virtual i2c_if                 vif;
  ic_cfg                         cfg;
  uvm_analysis_port #(ic_slv_item) slv_ap;

  st_e      st;
  int       bitcnt, wcnt, rcnt;
  bit [7:0] sh, tx;
  bit       ack_cur, rw, prev_scl, prev_sda;
  int unsigned n_stretch;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    slv_ap = new("slv_ap", this);
    if (!uvm_config_db #(virtual i2c_if)::get(this, "", "I2C_VIF", vif))
      `uvm_fatal(get_name(), "Could not retrieve virtual i2c_if I2C_VIF")
    if (!uvm_config_db #(ic_cfg)::get(this, "", "TB_CONFIG", cfg))
      `uvm_fatal(get_name(), "Could not retrieve ic_cfg TB_CONFIG")
  endfunction

  function void publish(bit is_tx, bit is_addr, bit [7:0] d, bit acked);
    ic_slv_item it = ic_slv_item::type_id::create("it");
    it.is_tx = is_tx; it.is_addr = is_addr; it.data = d; it.acked = acked;
    slv_ap.write(it);
  endfunction

  task run_phase(uvm_phase phase);
    bit s, d;
    st = S_IDLE; prev_scl = 1; prev_sda = 1;
    fork stretch_proc(); join_none
    forever begin
      @(vif.scl or vif.sda);
      s = (vif.scl === 1'b1);
      d = (vif.sda === 1'b1);
      if (s != prev_scl) begin
        if (s) on_scl_rise(d); else on_scl_fall();
      end
      if (d != prev_sda && s && prev_scl) begin   // SDA moved while SCL stayed high
        if (!d) on_start(); else on_stop();
      end
      prev_scl = s; prev_sda = d;
    end
  endtask

  function void on_start();
    st = S_ADDR; bitcnt = 0; wcnt = 0; rcnt = 0; sh = 0;
    vif.sda_slv_low = 0;
  endfunction

  function void on_stop();
    st = S_IDLE;
    vif.sda_slv_low = 0;
  endfunction

  function void start_tx();
    tx = cfg.rd_base + rcnt;
    bitcnt = 0;
    vif.sda_slv_low = !tx[7];
  endfunction

  function void on_scl_rise(bit d);
    case (st)
      S_ADDR, S_WDATA: begin
        bitcnt++;
        if (bitcnt <= 8) sh = {sh[6:0], d};
        if (bitcnt == 8) begin
          if (st == S_ADDR) begin
            ack_cur = (sh[7:1] == cfg.slave_addr) && !cfg.no_slave;
            rw      = sh[0];
          end
          else ack_cur = !cfg.nack_mask[wcnt];
          publish(0, st == S_ADDR, sh, ack_cur);
        end
      end
      S_RDATA: begin
        bitcnt++;
        if (bitcnt == 9) begin
          ack_cur = !d;      // master ACK = SDA low
          publish(1, 0, tx, ack_cur);
        end
      end
      default: ;
    endcase
  endfunction

  function void on_scl_fall();
    case (st)
      S_ADDR, S_WDATA: begin
        if (bitcnt == 8) vif.sda_slv_low = ack_cur;       // ACK during the 9th clock
        else if (bitcnt == 9) begin
          vif.sda_slv_low = 0;
          bitcnt = 0;
          if (st == S_ADDR) begin
            if (!ack_cur) st = S_WAIT;
            else if (rw) begin st = S_RDATA; start_tx(); end
            else st = S_WDATA;
          end
          else begin
            wcnt++;
            if (!ack_cur) st = S_WAIT;
          end
        end
      end
      S_RDATA: begin
        if (bitcnt >= 1 && bitcnt <= 7) vif.sda_slv_low = !tx[7 - bitcnt];
        else if (bitcnt == 8) vif.sda_slv_low = 0;         // release SDA for the master ACK
        else if (bitcnt == 9) begin
          if (ack_cur) begin rcnt++; start_tx(); end
          else begin st = S_WAIT; vif.sda_slv_low = 0; end
        end
      end
      default: ;
    endcase
  endfunction

  // Clock stretching: after a falling edge driven by the master the slave may keep SCL low for a while
  task stretch_proc();
    int unsigned n;
    forever begin
      @(negedge vif.scl);
      if (cfg.stretch_max > 0 && !vif.scl_slv_low && $urandom_range(99) < cfg.stretch_pct) begin
        n = $urandom_range(cfg.stretch_max, 1);
        vif.scl_slv_low = 1;
        n_stretch++;
        repeat (n) @(posedge vif.clk);
        vif.scl_slv_low = 0;
      end
    end
  endtask

endclass
