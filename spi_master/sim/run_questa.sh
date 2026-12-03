#!/usr/bin/env bash
# Compile and run one test with Questa (no make needed).
#   ./run_questa.sh [test_name] [extra vsim plusargs, e.g. +NUM_XFER=40]
#   BUG=1 ./run_questa.sh      uses dut/bugs/spi_shift_bug.v instead of dut/spi_shift.v
#   SEED=123 ./run_questa.sh   fixed seed (default: random)
set -u
HERE="$(cd "$(dirname "$0")" && { pwd -W 2>/dev/null || pwd; })"; R="$(cd "$HERE/.." && { pwd -W 2>/dev/null || pwd; })"; T="$R/tb"
TEST="${1:-spi_demo_test}"; shift || true
cd "$HERE" && rm -rf work && vlib work > /dev/null
: > compile.log
v() { vlog "$@" 2>&1 | tee -a compile.log | grep -E "^\*\* Error" ; true; }
SHIFT="$R/dut/spi_shift.v"; [ "${BUG:-0}" = 1 ] && SHIFT="$R/dut/bugs/spi_shift_bug.v"
v "+incdir+$R/dut" "$R/dut/spi_top.v" "$SHIFT" "$R/dut/spi_clgen.v"
v "+incdir+$T/env" "$R/inf/clk_rst_if.sv"
v "+incdir+$T/env" "$R/inf/spi_if.sv"
v "+incdir+$T/tlm" "$T/tlm/spi_tlm_pkg.svh"
v "+incdir+$T/cfg" "$T/cfg/spi_cfg_pkg.svh"
v "+incdir+$T/agt/master/seq" "$T/agt/master/seq/spi_seq_pkg.svh"
v "+incdir+$T/agt/master" "$T/agt/master/spi_agent_pkg.svh"
v "+incdir+$T/agt/slave" "$T/agt/slave/spi_slave_agent_pkg.svh"
v "+incdir+$T/tlm" "+incdir+$T/chk" "$T/chk/spi_chk_pkg.svh"
v "+incdir+$T/env" "$T/env/spi_env_pkg.svh"
v "+incdir+$T/env" "+incdir+$T/tst" "$T/tst/spi_test_pkg.svh"
v -sv "$T/env/top.sv"
grep -q "^\*\* Error" compile.log && { echo "COMPILE FAILED, see compile.log"; exit 1; }
vopt +acc top -o vopt_top > /dev/null 2>&1
vsim -c -sv_seed "${SEED:-random}" vopt_top -do sim.do "+UVM_TESTNAME=$TEST" "$@" 2>&1 | tee run.log
echo "---- summary ($TEST)"
grep -E "summary|UVM_(WARNING|ERROR|FATAL) :|\*\* Error" run.log | sed 's|.*\] ||'
echo "simulator errors (assertion failures): $(grep -c "^# \*\* Error" run.log)"
