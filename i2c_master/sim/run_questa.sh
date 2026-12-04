#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +NUM_RAND=300]
#   BUG=1 ./run_questa.sh      dut/bugs/i2c_master_byte_ctrl_bug.v (the ACK bit sent by the master is inverted)
#   BUG=2 ./run_questa.sh      dut/bugs/i2c_master_top_bug.v (IACK does not clear the interrupt flag)
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-ic_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
TOP="$R/dut/i2c_master_top.v"; BYTE="$R/dut/i2c_master_byte_ctrl.v"
[ "${BUG:-0}" = 1 ] && BYTE="$R/dut/bugs/i2c_master_byte_ctrl_bug.v"
[ "${BUG:-0}" = 2 ] && TOP="$R/dut/bugs/i2c_master_top_bug.v"
v "+incdir+$R/dut" "$TOP" "$BYTE" "$R/dut/i2c_master_bit_ctrl.v"
v "$R/inf/clk_rst_if.sv"
v "$R/inf/i2c_if.sv"
v "+incdir+$T/tlm" "$T/tlm/ic_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/ic_cfg_pkg.svh"
v "+incdir+$T/seq" "$T/seq/ic_seq_pkg.svh"
v "+incdir+$T/agt" "$T/agt/ic_agent_pkg.svh"
v "+incdir+$T/chk" "$T/chk/ic_chk_pkg.svh"
v "+incdir+$T/env" "$T/env/ic_env_pkg.svh"
v "+incdir+$T/tst" "$T/tst/ic_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
vsim -c -coverage -sv_seed "${SEED:-random}" vopt_top -do cov.do "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "summary|UVM_(WARNING|ERROR|FATAL) :" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
