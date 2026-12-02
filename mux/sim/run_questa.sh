#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +NUM_RAND=120]
#   BUG=1 ./run_questa.sh      dut/bugs/mux_bug_order.sv (least significant byte first)
#   BUG=2 ./run_questa.sh      dut/bugs/mux_bug_full.sv (q_full at 5 outstanding words)
#   DUT_FILE=<path> ./run_questa.sh   run another DUT with the same module name and ports (for example the course mux)
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-mx_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
DUT="$R/dut/mux.sv"; [ "${BUG:-0}" = 1 ] && DUT="$R/dut/bugs/mux_bug_order.sv"; [ "${BUG:-0}" = 2 ] && DUT="$R/dut/bugs/mux_bug_full.sv"
[ -n "${DUT_FILE:-}" ] && DUT="$DUT_FILE"
v -sv "$DUT"
v "$R/inf/clk_rst_if.sv"
v "$R/inf/mux_if.sv"
v "+incdir+$T/tlm" "$T/tlm/mx_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/mx_cfg_pkg.svh"
v "+incdir+$T/seq" "$T/seq/mx_seq_pkg.svh"
v "+incdir+$T/agt" "$T/agt/mx_agent_pkg.svh"
v "+incdir+$T/chk" "$T/chk/mx_chk_pkg.svh"
v "+incdir+$T/env" "$T/env/mx_env_pkg.svh"
v "+incdir+$T/tst" "$T/tst/mx_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
vsim -c -coverage -sv_seed "${SEED:-random}" vopt_top -do cov.do "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "summary|UVM_(WARNING|ERROR|FATAL) :" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
