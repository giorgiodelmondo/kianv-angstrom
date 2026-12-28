# SPDX-License-Identifier: Apache-2.0
# Run in the lvdsim shell: add the signals to the wave window, then run.
add wave -divider {Board}
add wave /board/clk
add wave /board/reset_n
add wave /halted
add wave -divider {CPU}
add wave -radix hexadecimal /board/system/cpu/pc
add wave -radix hexadecimal /board/system/cpu/insn
add wave /board/system/cpu/machine_mode_o
add wave -radix unsigned /board/system/cpu/trap_cause
add wave -divider {Memory bus}
add wave /board/system/valid
add wave /board/system/fetch
add wave /board/system/ready
add wave -radix hexadecimal /board/system/paddr
add wave -radix hexadecimal /board/system/wdata
add wave -radix hexadecimal /board/system/wstrb
add wave -radix hexadecimal /board/system/rdata
add wave -divider {QSPI PMOD}
add wave /cs_n
add wave /sclk
add wave -radix hexadecimal /dq
add wave -radix unsigned /nor_flash/reads
add wave -radix unsigned /psram_a/reads
add wave -radix unsigned /psram_a/writes
add wave -divider {Console}
add wave /uart_tx
add wave /uart_rx
add wave -radix ascii /terminal/ch
run 3 ms
