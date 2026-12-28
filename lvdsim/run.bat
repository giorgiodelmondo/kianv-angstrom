@echo off
rem SPDX-License-Identifier: Apache-2.0
rem Simulate KianV Angstroem on the iCEstick board with lvdsim. The options are those of run.sh: see run.bat --help.
setlocal
set "BATCH=" & set "IMAGE=" & set "UNTIL=" & set "BAUD=" & set "ARGS="
:next
if "%~1"=="" goto ready
if "%~1"=="--help" goto help
if "%~1"=="-h" goto help
if "%~1"=="/?" goto help
if /i "%~1"=="--batch" (set "BATCH=1" & shift /1 & goto next)
if /i "%~1"=="/batch" (set "BATCH=1" & shift /1 & goto next)
if /i "%~1"=="--bios" (set "IMAGE=bios" & shift /1 & goto next)
if /i "%~1"=="--real-baud" (set "BAUD=+define+REAL_BAUD" & shift /1 & goto next)
if /i "%~1"=="--exact" (set ARGS=%ARGS% +exact& shift /1 & goto next)
if /i "%~1"=="--image" (set "IMAGE=%~f2" & goto value)
if /i "%~1"=="--until" (set "UNTIL=%~2" & goto value)
if /i "%~1"=="--type" (set ARGS=%ARGS% "+type=%~2"& goto value)
if /i "%~1"=="--type-gap" (set ARGS=%ARGS% +type_gap_us=%~2& goto value)
if /i "%~1"=="--max-ms" (set ARGS=%ARGS% +max_ms=%~2& goto value)
echo Unknown argument "%~1" ^(try --help^). 1>&2
exit /b 2
:value
if "%~2"=="" (echo %~1 needs a value ^(try --help^). 1>&2 & exit /b 2)
shift /1
shift /1
goto next

:ready
cd /d "%~dp0"
if not defined IMAGE goto image_ok
if not "%IMAGE%"=="bios" goto image_file
set "IMAGE=sw/bios.bin"
if not defined UNTIL set "UNTIL=All tests passed"
:image_file
if not exist "%IMAGE%" (echo Cannot find the image "%IMAGE%". 1>&2 & exit /b 1)
set ARGS=%ARGS% "+image=%IMAGE:\=/%"
:image_ok
if defined UNTIL set ARGS=%ARGS% "+until=%UNTIL%"
set "RUNNER=lvdsim-gui"
if defined BATCH set "RUNNER=vsim"
for %%T in (vlib vlog %RUNNER%) do where %%T >nul 2>nul || (echo Cannot find %%T on PATH. Put the lvdsim folder on PATH: https://github.com/giorgiodelmondo/lvdSim/releases 1>&2 & exit /b 1)
vlib work || exit /b 1
vlog -sv %BAUD% -f files.f || exit /b 1
if defined BATCH goto batch
echo Starting the GUI with sim.do; close the window to end the run.
start "" /wait lvdsim-gui %LVDSIM_GUI_ARGS% -do sim.do work.angstrom_tb %ARGS%
exit /b %errorlevel%
:batch
vsim -c -do "run -all; quit" work.angstrom_tb %ARGS%
exit /b %errorlevel%

:help
echo Simulate KianV Angstroem on the iCEstick board with lvdsim.
echo   run.bat                 compile, open the GUI with sim.do and run the first 3 ms of the test program
echo   run.bat --batch         without a window: print the console output to the end of the program
echo Program in the NOR flash ^(default: sw\hello.hex, a small test program^):
echo   --bios                  the project's boot code and BIOS with a small supervisor program ^(sw\bios.bin^)
echo   --image FILE            an 8 MiB image, for example ..\build\pmod-nor.bin with Linux
echo Options:
echo   --type "TEXT"           type this line when the prompt "# " appears
echo   --type-gap US           pause between typed characters in microseconds ^(default 30; for Linux 30000^)
echo   --until "TEXT"          stop when the console has printed TEXT
echo   --max-ms N              stop after N ms of simulated time
echo   --real-baud             115200 baud in place of 3.75 Mbaud
echo   --exact                 keep the copy of the kernel to PSRAM and the 1.5 s wait of the BIOS ^(180 million clocks^)
echo Needs vlib vlog vsim ^(and lvdsim-gui^) on PATH: https://github.com/giorgiodelmondo/lvdSim/releases
echo LVDSIM_GUI_ARGS adds GUI options.
exit /b 0
