#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs]
#   BUG=1 ./run_questa.sh      uses dut/bugs/receiver_bug.v instead of dut/receiver.v
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-uart_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
DUT="$R/dut/receiver.v"; [ "${BUG:-0}" = 1 ] && DUT="$R/dut/bugs/receiver_bug.v"
v "+incdir+$R/dut" "$DUT"
v "+incdir+$T/env" "$R/inf/clk_rst_if.sv"
v "+incdir+$T/env" "$R/inf/uart_if.sv"
v "+incdir+$T/tlm" "+incdir+$T/env" "$T/tlm/uart_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/uart_cfg_pkg.svh"
v "+incdir+$T/agt/master/seq" "+incdir+$T/env" "$T/agt/master/seq/uart_seq_pkg.svh"
v "+incdir+$T/agt/master" "+incdir+$T/env" "$T/agt/master/uart_agent_pkg.svh"
v "+incdir+$T/agt/slave" "+incdir+$T/env" "$T/agt/slave/uart_slave_agent_pkg.svh"
v "+incdir+$T/tlm" "+incdir+$T/env" "+incdir+$T/chk" "$T/chk/uart_chk_pkg.svh"
v "+incdir+$T/cov" "+incdir+$T/env" "$T/cov/uart_cov_pkg.svh"
v "+incdir+$T/env" "$T/env/uart_env_pkg.svh"
v "+incdir+$T/env" "+incdir+$T/tst" "$T/tst/uart_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
vsim -c -coverage -sv_seed "${SEED:-random}" vopt_top -do cov.do "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "n_act=|rx_data=|UVM_(WARNING|ERROR|FATAL) :|\*\* Error" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
