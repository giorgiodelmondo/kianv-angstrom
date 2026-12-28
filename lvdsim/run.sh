#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Simulate KianV Angstroem on the iCEstick board with lvdsim.
#   ./run.sh                 compile, open the GUI with sim.do and run the first 3 ms of the test program
#   ./run.sh --batch         without a window: print the console output to the end of the program
# Program in the NOR flash (default: sw/hello.hex, a small test program):
#   --bios                   the project's boot code and BIOS with a small supervisor program (sw/bios.bin)
#   --image FILE             an 8 MiB image, for example ../build/pmod-nor.bin with Linux
# Options:
#   --type TEXT              type this line when the prompt "# " appears
#   --type-gap US            pause between typed characters in microseconds (default 30; for Linux 30000)
#   --until TEXT             stop when the console has printed TEXT
#   --max-ms N               stop after N ms of simulated time
#   --real-baud              115200 baud in place of 3.75 Mbaud
#   --exact                  keep the copy of the kernel to PSRAM and the 1.5 s wait of the BIOS (180 million clocks)
#   --help
# Needs vlib vlog vsim (and lvdsim-gui) on PATH: https://github.com/giorgiodelmondo/lvdSim/releases
# LVDSIM_GUI_ARGS adds GUI options.
set -e
BATCH=0 IMAGE= TYPE= GAP= UNTIL= MAX= BAUD= EXACT=
need() { [ $# -ge 2 ] || { echo "$1 needs a value (try --help)." >&2; exit 2; }; }
while [ $# -gt 0 ]; do
    case "$1" in
        --help|-h) sed -n '3,/^# LVDSIM/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        --batch) BATCH=1 ;;
        --bios) IMAGE=bios ;;
        --image) need "$@"; IMAGE=$2; shift ;;
        --type) need "$@"; TYPE=$2; shift ;;
        --type-gap) need "$@"; GAP=$2; shift ;;
        --until) need "$@"; UNTIL=$2; shift ;;
        --max-ms) need "$@"; MAX=$2; shift ;;
        --real-baud) BAUD=+define+REAL_BAUD ;;
        --exact) EXACT=+exact ;;
        *) echo "Unknown argument '$1' (try --help)." >&2; exit 2 ;;
    esac
    shift
done
# The path of the image is relative to the folder of the caller
case "$IMAGE" in
    ""|bios) ;;
    *) [ -f "$IMAGE" ] || { echo "Cannot find the image '$IMAGE'." >&2; exit 1; }
       IMAGE=$(cd "$(dirname "$IMAGE")" && { pwd -W 2>/dev/null || pwd; })/$(basename "$IMAGE") ;;
esac
cd "$(dirname "$0")"
if [ "$IMAGE" = bios ]; then
    IMAGE=sw/bios.bin
    [ -n "$UNTIL" ] || UNTIL="All tests passed"
fi
GUI=lvdsim-gui
[ $BATCH = 1 ] && GUI=vsim
for t in vlib vlog $GUI; do
    command -v $t >/dev/null 2>&1 || { echo "Cannot find '$t' on PATH. Put the lvdsim folder on PATH (https://github.com/giorgiodelmondo/lvdSim/releases)." >&2; exit 1; }
done
set --
[ -z "$IMAGE" ] || set -- "$@" "+image=$IMAGE"
[ -z "$TYPE" ] || set -- "$@" "+type=$TYPE"
[ -z "$GAP" ] || set -- "$@" "+type_gap_us=$GAP"
[ -z "$UNTIL" ] || set -- "$@" "+until=$UNTIL"
[ -z "$MAX" ] || set -- "$@" "+max_ms=$MAX"
[ -z "$EXACT" ] || set -- "$@" "$EXACT"
vlib work
vlog -sv $BAUD -f files.f
if [ $BATCH = 1 ]; then
    vsim -c -do "run -all; quit" work.angstrom_tb "$@"
else
    echo "Starting the GUI with sim.do; close the window to end the run."
    lvdsim-gui $LVDSIM_GUI_ARGS -do sim.do work.angstrom_tb "$@"
fi
