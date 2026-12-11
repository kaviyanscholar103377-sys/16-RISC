#!/usr/bin/env bash
# run_tests.sh - compile and run every testbench with Icarus Verilog (Linux / macOS / Git Bash)
# Usage: ./run_tests.sh            (run from the project root)
set -u
cd "$(dirname "$0")"
mkdir -p sim

RTL="rtl/alu.v rtl/register_file.v rtl/program_counter.v rtl/instruction_memory.v rtl/data_memory.v rtl/control_unit.v rtl/cpu_top.v"
fail=0

run() {   # run <name> <extra iverilog args> <testbench file>
    local name=$1 args=$2 tb=$3
    echo "==================== $name ===================="
    if ! iverilog -g2012 -Wall $args -o "sim/$name.vvp" $RTL "$tb"; then
        echo "COMPILE ERROR in $name"; fail=1; return
    fi
    vvp -n "sim/$name.vvp" | tee "sim/$name.log"
    if ! grep -q "ALL TESTS PASSED" "sim/$name.log"; then fail=1; fi
}

run tb_alu           ""            tb/tb_alu.v
run tb_register_file ""            tb/tb_register_file.v
run tb_pc_memory     ""            tb/tb_pc_memory.v
run tb_cpu           ""            tb/tb_cpu.v
run tb_cpu_full      "-DFULL_TEST" tb/tb_cpu.v

echo
if [ $fail -eq 0 ]; then
    echo ">>> REGRESSION PASSED: all testbenches passed"
else
    echo ">>> REGRESSION FAILED: see sim/*.log"
fi
exit $fail
