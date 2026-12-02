#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +NUM_WRITE=40]
#   BUG=1 ./run_questa.sh      dut/bugs/transmitter_bug.v (data bit order reversed)
#   BUG=2 ./run_questa.sh      dut/bugs/transmitter_bug_timing.v (data bit one clock too short)
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-utx_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
DUT="$R/dut/transmitter.v"; [ "${BUG:-0}" = 1 ] && DUT="$R/dut/bugs/transmitter_bug.v"; [ "${BUG:-0}" = 2 ] && DUT="$R/dut/bugs/transmitter_bug_timing.v"
v "+incdir+$R/dut" "$DUT"
v "$R/inf/clk_rst_if.sv"
v "$R/inf/utx_if.sv"
v "+incdir+$T/tlm" "$T/tlm/utx_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/utx_cfg_pkg.svh"
v "+incdir+$T/agt/master/seq" "$T/agt/master/seq/utx_seq_pkg.svh"
v "+incdir+$T/agt/master" "$T/agt/master/utx_agent_pkg.svh"
v "+incdir+$T/agt/slave" "$T/agt/slave/utx_mon_pkg.svh"
v "+incdir+$T/chk" "$T/chk/utx_chk_pkg.svh"
v "+incdir+$T/cov" "$T/cov/utx_cov_pkg.svh"
v "+incdir+$T/env" "$T/env/utx_env_pkg.svh"
v "+incdir+$T/tst" "$T/tst/utx_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
vsim -c -coverage -sv_seed "${SEED:-random}" vopt_top -do cov.do "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "summary|tx_data=|UVM_(WARNING|ERROR|FATAL) :|\*\* Error" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
