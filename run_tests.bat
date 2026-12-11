@echo off
REM run_tests.bat - compile and run every testbench with Icarus Verilog (Windows)
REM Usage: double-click, or run "run_tests.bat" in the VS Code terminal from the project root
setlocal enabledelayedexpansion
cd /d "%~dp0"
if not exist sim mkdir sim

set RTL=rtl\alu.v rtl\register_file.v rtl\program_counter.v rtl\instruction_memory.v rtl\data_memory.v rtl\control_unit.v rtl\cpu_top.v
set FAIL=0

call :run tb_alu           ""            tb\tb_alu.v
call :run tb_register_file ""            tb\tb_register_file.v
call :run tb_pc_memory     ""            tb\tb_pc_memory.v
call :run tb_cpu           ""            tb\tb_cpu.v
call :run tb_cpu_full      "-DFULL_TEST" tb\tb_cpu.v

echo.
if "%FAIL%"=="0" (echo ^>^>^> REGRESSION PASSED: all testbenches passed) else (echo ^>^>^> REGRESSION FAILED: see sim\*.log)
exit /b %FAIL%

:run
echo ==================== %1 ====================
iverilog -g2012 -Wall %~2 -o sim\%1.vvp %RTL% %3
if errorlevel 1 (echo COMPILE ERROR in %1 & set FAIL=1 & goto :eof)
vvp -n sim\%1.vvp > sim\%1.log
type sim\%1.log
findstr /c:"ALL TESTS PASSED" sim\%1.log >nul || set FAIL=1
goto :eof
