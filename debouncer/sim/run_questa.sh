#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +NUM_RAND=800]
#   BUG=1 ./run_questa.sh      dut/bugs/debouncer_bug_thresh.sv (threshold one clock short)
#   BUG=2 ./run_questa.sh      dut/bugs/debouncer_bug_fall.sv (no falling edge pulse)
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-db_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
DUT="$R/dut/debouncer.sv"; [ "${BUG:-0}" = 1 ] && DUT="$R/dut/bugs/debouncer_bug_thresh.sv"; [ "${BUG:-0}" = 2 ] && DUT="$R/dut/bugs/debouncer_bug_fall.sv"
v -sv "$DUT"
v "$R/inf/clk_rst_if.sv"
v "$R/inf/db_if.sv"
v "+incdir+$T/tlm" "$T/tlm/db_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/db_cfg_pkg.svh"
v "+incdir+$T/seq" "$T/seq/db_seq_pkg.svh"
v "+incdir+$T/agt" "$T/agt/db_agent_pkg.svh"
v "+incdir+$T/chk" "$T/chk/db_chk_pkg.svh"
v "+incdir+$T/env" "$T/env/db_env_pkg.svh"
v "+incdir+$T/tst" "$T/tst/db_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
vsim -c -coverage -sv_seed "${SEED:-random}" vopt_top -do cov.do "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "summary|cg_db=|UVM_(WARNING|ERROR|FATAL) :" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
