#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +NUM_RAND=800]
#   BUG=1 ./run_questa.sh      dut/bugs/ahb2apb_bug_wdata.sv (write data taken in the address phase)
#   BUG=2 ./run_questa.sh      dut/bugs/ahb2apb_bug_resp.sv (the error response lasts one clock)
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-ha_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
DUT="$R/dut/ahb2apb.sv"; [ "${BUG:-0}" = 1 ] && DUT="$R/dut/bugs/ahb2apb_bug_wdata.sv"; [ "${BUG:-0}" = 2 ] && DUT="$R/dut/bugs/ahb2apb_bug_resp.sv"
v -sv "$DUT"
v "$R/inf/clk_rst_if.sv"
v "$R/inf/ha_if.sv"
v "+incdir+$T/tlm" "$T/tlm/ha_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/ha_cfg_pkg.svh"
v "+incdir+$T/seq" "$T/seq/ha_seq_pkg.svh"
v "+incdir+$T/agt" "$T/agt/ha_agent_pkg.svh"
v "+incdir+$T/chk" "$T/chk/ha_chk_pkg.svh"
v "+incdir+$T/env" "$T/env/ha_env_pkg.svh"
v "+incdir+$T/tst" "$T/tst/ha_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
vsim -c -coverage -sv_seed "${SEED:-random}" vopt_top -do cov.do "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "summary|cg_xfer=|cg_err=|cg_ahb=|UVM_(WARNING|ERROR|FATAL) :" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
