// SPDX-License-Identifier: Apache-2.0
// Values of boards/icestick/profile.h. The project's Makefile generates this file with sed;
// it is written out here so that the simulation needs no make. Keep the two in step.
`define KIANV_BOARD_CLK_HZ        60000000
`define KIANV_BOARD_DATAPATH_WIDTH 8
`define KIANV_BOARD_UART_BASE     32'h10000000
`define KIANV_BOARD_MTIMECMP_BASE 32'h02004000
`define KIANV_BOARD_MTIME_BASE    32'h0200bff8
`define KIANV_BOARD_RAM_BASE      32'h80000000
`define KIANV_BOARD_NOR_BASE      32'h20000000
// The software does not set the baud rate, so a faster line changes nothing but the waiting time.
`ifdef REAL_BAUD
`define KIANV_BOARD_UART_BAUD     115200
`else
`define KIANV_BOARD_UART_BAUD     3750000
`endif
