// SPDX-License-Identifier: Apache-2.0
// Sources of the iCEstick design (boards/common/rtl.mk) and the testbench.
// Paths are relative to the folder lvdsim.
+incdir+tb
../rtl/kianv_angstrom_pkg.sv
../rtl/memory/sram_1r1w.sv
../rtl/mmu/sv32_tlb.sv
../rtl/cpu/alu.sv
../rtl/cpu/instruction_decoder.sv
../rtl/cpu/immediate_extend.sv
../rtl/cpu/register_file.sv
../rtl/cpu/control_unit.sv
../rtl/cpu/fetch_unit.sv
../rtl/cpu/branch_condition.sv
../rtl/cpu/iterative_shifter.sv
../rtl/cpu/load_alignment.sv
../rtl/cpu/store_alignment.sv
../rtl/cpu/execution_unit.sv
../rtl/cpu/load_store_unit.sv
../rtl/cpu/cpu_datapath.sv
../rtl/cpu/machine_mode_mmio.sv
../rtl/cpu/kianv_angstrom_cpu.sv
../rtl/peripherals/console_uart.sv
../rtl/peripherals/machine_timer.sv
../rtl/memory/unified_cache.sv
../rtl/memory/qspi_memory_controller.sv
../rtl/soc/soc_address_map.sv
../rtl/soc/kianv_angstrom_soc.sv
../boards/common/qspi_clock.sv
../boards/common/qspi_pads.sv
../boards/common/uart_activity_leds.sv
../boards/icestick/icestick_top.sv
tb/sb_pll40_core.sv
tb/qspi_psram.sv
tb/qspi_nor.sv
tb/uart_terminal.sv
tb/angstrom_tb.sv
