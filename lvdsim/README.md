# Simulating KianV Ångström with lvdsim

The complete iCEstick design (`boards/icestick/icestick_top.sv`) with models of what is around it: the PLL, the QSPI PMOD (a NOR
flash and two PSRAM chips of 8 MiB) and a serial terminal. The project's files are not changed.

Install [lvdsim](https://github.com/giorgiodelmondo/lvdSim/releases) 0.4.0 or later, or unpack its portable package, and put its folder on `PATH`. Then:

| Command (`run.bat` takes the same options) | What it does |
|---|---|
| `./run.sh` | opens the GUI with `sim.do` and runs the first 3 ms of the test program |
| `./run.sh --batch --type "hello"` | the whole test program without a window: PSRAM, code from PSRAM, timer, console input |
| `./run.sh --batch --bios` | the project's own boot code and BIOS, then a small supervisor program: Sv32, emulated MUL and AMO |
| `./run.sh --batch --image ../build/pmod-nor.bin --until "# "` | Linux up to the shell prompt, see below |

`./run.sh --help` lists all the options. The console output is also written to `uart.txt`.

## Linux

`./build.sh` in the project folder (on Linux or in WSL) makes `build/pmod-nor.bin`. It downloads Linux and Buildroot.
With Debian's own tools: `./build.sh --system`, with `gcc-riscv64-unknown-elf lld genromfs device-tree-compiler bc bison flex cpio
rsync unzip wget file yosys nextpnr-ice40 fpga-icestorm`; `make build/pmod-nor.bin` makes only the memory image and needs no FPGA tools. In WSL, Buildroot refuses a
`PATH` with spaces: leave the Windows folders out of it.

The boot is long: BusyBox starts after about 19 s of board time and the shell prompt comes after 33 s, two billion clocks at 60 MHz.
lvdsim simulates 1.5 to 2 ms of board time per second, so the prompt takes five to six hours. The first kernel messages come after about a
minute. Shorter runs: `--until "Run /init"` (about 10 s of board time) or `--max-ms 500`. "Could not mount /data" is expected, see below.

Checked on 2026-12-28 with lvdsim 0.4.0: the two test programs run to the end, on Windows and on Linux, and Linux 7.4 starts (the run was not followed to the prompt). The same
testbench compiled with Verilator gives the same times and memory accesses for the BIOS program, and there Linux gets to the prompt, in 25 minutes.

To type a command at the prompt: `--type "cat /proc/cpuinfo" --type-gap 30000 --until "sv32"`. Linux reads the UART 30 times a second,
so the characters must come slowly.

## Differences from the board

- The console runs at 3.75 Mbaud; the software does not set the rate. `--real-baud` gives 115200 baud.
- Two waits of the start are cut short; `--exact` keeps them. The testbench places the kernel in PSRAM, which the boot code would
  copy word by word, and moves the timer forward by 2 s where the BIOS waits 1.5 s before its banner.
- The configuration flash of the iCEstick (`/data` in Linux) is not modelled.
- The PSRAM starts with zeros, and the models do not check timing.

## Files

| File | |
|---|---|
| `files.f` | the design files in the order of compilation, and the testbench |
| `tb/angstrom_tb.sv` | top level: board, memories, terminal, end of the run |
| `tb/qspi_psram.sv`, `tb/qspi_nor.sv`, `tb/sb_pll40_core.sv`, `tb/uart_terminal.sv` | the models |
| `tb/board_profile.svh` | the values of `boards/icestick/profile.h`; keep the two in step |
| `sw/hello.S`, `sw/super.S` | the two test programs, built with `sw/build.sh` (needs `gcc-riscv64-unknown-elf`); the results `hello.hex` and `bios.bin` are kept |
