#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +NUM_RAND=800]
#   BUG=1 ./run_questa.sh      dut/bugs/divider_bug_equal.sv (equal partial remainder is not subtracted)
#   BUG=2 ./run_questa.sh      dut/bugs/divider_bug_div0.sv (div0 is not cleared by a normal division)
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-dv_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
DUT="$R/dut/divider.sv"; [ "${BUG:-0}" = 1 ] && DUT="$R/dut/bugs/divider_bug_equal.sv"; [ "${BUG:-0}" = 2 ] && DUT="$R/dut/bugs/divider_bug_div0.sv"
v -sv "$DUT"
v "$R/inf/clk_rst_if.sv"
v "$R/inf/dv_if.sv"
v "+incdir+$T/tlm" "$T/tlm/dv_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/dv_cfg_pkg.svh"
v "+incdir+$T/seq" "$T/seq/dv_seq_pkg.svh"
v "+incdir+$T/agt" "$T/agt/dv_agent_pkg.svh"
v "+incdir+$T/chk" "$T/chk/dv_chk_pkg.svh"
v "+incdir+$T/env" "$T/env/dv_env_pkg.svh"
v "+incdir+$T/tst" "$T/tst/dv_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
vsim -c -coverage -sv_seed "${SEED:-random}" vopt_top -do cov.do "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "summary|cg_div=|UVM_(WARNING|ERROR|FATAL) :" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
