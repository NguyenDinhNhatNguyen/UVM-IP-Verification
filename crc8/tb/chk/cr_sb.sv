// Reference model of the CRC register (polynomial division, not the shift loop of the RTL), checked every clock.
// The standard vector "123456789" is checked against the constant 0xF4 of the CRC catalogue, which does not
// depend on this model.
class cr_sb extends uvm_scoreboard;

  `uvm_component_utils(cr_sb)

  uvm_analysis_imp #(cr_cycle, cr_sb) cyc_imp;

  bit [7:0]    m_crc, last_byte;
  bit          prev_valid, started, std_pending;
  bit [7:0]    msg[$];
  int unsigned since_valid;
  int unsigned n_byte, n_ok, n_bad, n_std_ok, n_std_bad;

  // coverage variables
  bit [7:0]    c_data;
  int unsigned c_gap, c_len;
  bit [1:0]    c_start;    // 0 none, 1 with a byte, 2 alone

  covergroup cg_crc;
    cp_data: coverpoint c_data { bins zero = {8'h00}; bins ones = {8'hFF}; bins a55 = {8'h55}; bins aAA = {8'hAA}; bins mixed = default; }
    cp_start: coverpoint c_start { bins none = {0}; bins with_byte = {1}; bins alone = {2}; }
    cp_gap: coverpoint c_gap { bins back_to_back = {0}; bins gap_1_2 = {[1:2]}; bins gap_3_plus = {[3:$]}; }
  endgroup

  covergroup cg_len;
    cp_len: coverpoint c_len { bins one = {1}; bins short = {[2:4]}; bins mid = {[5:9]}; bins long = {[10:16]}; }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    cyc_imp = new("cyc_imp", this);
    cg_crc  = new;
    cg_len  = new;
  endfunction

  // CRC-8 update by polynomial division: remainder of ((crc ^ data) * x^8) divided by x^8 + x^2 + x + 1
  function bit [7:0] upd(bit [7:0] c, bit [7:0] d);
    bit [15:0] r;
    r = {c ^ d, 8'h00};
    for (int i = 15; i >= 8; i--)
      if (r[i]) r = r ^ (16'h0107 << (i - 8));
    return r[7:0];
  endfunction

  function bit is_std();
    bit [7:0] s[9] = '{8'h31, 8'h32, 8'h33, 8'h34, 8'h35, 8'h36, 8'h37, 8'h38, 8'h39};
    if (msg.size() != 9) return 0;
    foreach (s[i]) if (msg[i] != s[i]) return 0;
    return 1;
  endfunction

  function void write(cr_cycle c);
    bit [7:0] base;

    if (c.rst) begin
      m_crc = 0; prev_valid = 0; std_pending = 0; since_valid = 1000; msg.delete(); started = 1;
      return;
    end
    if (!started) return;

    // register values before this clock edge
    if (c.crc !== m_crc)
      `uvm_error(get_name(), $sformatf("crc: EXPECTED 0x%02h ACTUAL 0x%02h", m_crc, c.crc))
    if (c.crc_valid !== prev_valid)
      `uvm_error(get_name(), $sformatf("crc_valid: EXPECTED %0b ACTUAL %0b", prev_valid, c.crc_valid))
    if (prev_valid) begin
      n_byte++;
      if (c.crc === m_crc) begin
        n_ok++;
        `uvm_info(get_name(), $sformatf("BYTE #%0d (0x%02h): EXPECTED crc=0x%02h  ACTUAL crc=0x%02h  MATCHED", n_byte, last_byte, m_crc, c.crc), UVM_NONE)
      end else begin
        n_bad++;
        `uvm_error(get_name(), $sformatf("BYTE #%0d (0x%02h): EXPECTED crc=0x%02h  ACTUAL crc=0x%02h  MISMATCHED", n_byte, last_byte, m_crc, c.crc))
      end
    end
    if (std_pending) begin
      if (c.crc === 8'hF4) begin
        n_std_ok++;
        `uvm_info(get_name(), $sformatf("STANDARD VECTOR \"123456789\": catalogue value 0xF4  ACTUAL crc=0x%02h  MATCHED", c.crc), UVM_NONE)
      end else begin
        n_std_bad++;
        `uvm_error(get_name(), $sformatf("STANDARD VECTOR \"123456789\": catalogue value 0xF4  ACTUAL crc=0x%02h  MISMATCHED", c.crc))
      end
      std_pending = 0;
    end

    // coverage
    if (c.valid || c.start) begin
      c_data  = c.data;
      c_start = c.start ? (c.valid ? 2'd1 : 2'd2) : 2'd0;
      c_gap   = (since_valid > 1000) ? 0 : since_valid;
      cg_crc.sample();
    end
    if (c.start && msg.size() > 0) begin c_len = (msg.size() > 16) ? 16 : msg.size(); cg_len.sample(); end

    // update (rules C2, C3, C5)
    base = c.start ? 8'h00 : m_crc;
    if (c.start) msg.delete();
    if (c.valid) begin
      m_crc = upd(base, c.data);
      last_byte = c.data;
      msg.push_back(c.data);
      if (is_std()) std_pending = 1;
      since_valid = 0;
    end else begin
      m_crc = base;
      if (since_valid < 1000) since_valid++;
    end
    prev_valid = c.valid;
  endfunction

  function void report_phase(uvm_phase phase);
    `uvm_info(get_name(), $sformatf("summary: bytes=%0d matched=%0d mismatched=%0d standard_vector_ok=%0d standard_vector_bad=%0d cg_crc=%0.1f%% cg_len=%0.1f%%",
              n_byte, n_ok, n_bad, n_std_ok, n_std_bad, cg_crc.get_inst_coverage(), cg_len.get_inst_coverage()), UVM_NONE)
  endfunction

endclass
