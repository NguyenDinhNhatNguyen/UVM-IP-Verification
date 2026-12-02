//***************************************************************************************************************
// Clock and reset module
//***************************************************************************************************************
`timescale 1ns/1ps

interface uart_if (input logic clk, input logic rst);

  logic uart_clk;
  logic rx_data;
  wire  o_valid;
  wire [7:0] o_data;

  // Generate uart_clk to be used to send rx_data
	initial begin
    rx_data = 1;
		uart_clk = 1;
		forever begin
      // The BAUD rate is 115200
      // The clk 10Mhz
      // clk periods per bit is 88
      repeat (44) @(posedge clk);
			uart_clk = ~uart_clk;
		end
	end

  //
  // Assertions for item 2: o_data_stable
  //
  A_DATA_STABLE_VALID: assert property (@(posedge clk) disable iff (rst)
    o_valid |-> $stable(o_data)) else $error("A_DATA_STABLE_VALID: o_data changed when o_valid rose");

  A_DATA_HOLD: assert property (@(posedge clk) disable iff (rst)
    ($past(o_valid) === 1'b1 && !o_valid) |-> ($stable(o_data)[*1:$] ##0 $fell(rx_data))) else $error("A_DATA_HOLD: o_data changed before next start bit");

  A_VALID_PULSE: assert property (@(posedge clk) disable iff (rst)
    o_valid |=> !o_valid) else $error("A_VALID_PULSE: o_valid high for more than one clock");

  A_DATA_KNOWN: assert property (@(posedge clk) disable iff (rst)
    o_valid |-> !$isunknown(o_data)) else $error("A_DATA_KNOWN: o_data is X/Z when o_valid is high");

  C_VALID: cover property (@(posedge clk) o_valid);
  C_HOLD:  cover property (@(posedge clk) $fell(o_valid) ##[1:$] $fell(rx_data));

endinterface
