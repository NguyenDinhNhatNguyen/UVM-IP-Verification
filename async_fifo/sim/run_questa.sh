#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +WR_PERIOD=25 +RD_PERIOD=10]
#   BUG=1 ./run_questa.sh      dut/bugs/async_fifo_bug_full.sv (wrong full compare (no MSB inversion))
#   BUG=2 ./run_questa.sh      dut/bugs/async_fifo_bug_empty.sv (empty compared with the current read pointer instead of the next one)
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-af_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
DUT="$R/dut/async_fifo.sv"; [ "${BUG:-0}" = 1 ] && DUT="$R/dut/bugs/async_fifo_bug_full.sv"; [ "${BUG:-0}" = 2 ] && DUT="$R/dut/bugs/async_fifo_bug_empty.sv"
v -sv "$DUT"
v "$R/inf/afifo_if.sv"
v "+incdir+$T/tlm" "$T/tlm/af_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/af_cfg_pkg.svh"
v "+incdir+$T/seq" "$T/seq/af_seq_pkg.svh"
v "+incdir+$T/agt" "$T/agt/af_agent_pkg.svh"
v "+incdir+$T/chk" "$T/chk/af_chk_pkg.svh"
v "+incdir+$T/env" "$T/env/af_env_pkg.svh"
v "+incdir+$T/tst" "$T/tst/af_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
vsim -c -coverage -sv_seed "${SEED:-random}" vopt_top -do cov.do "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "summary|cg_af=|UVM_(WARNING|ERROR|FATAL) :" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
