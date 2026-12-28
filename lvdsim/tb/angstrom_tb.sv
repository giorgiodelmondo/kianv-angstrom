// SPDX-License-Identifier: Apache-2.0
// KianV Angstroem on the iCEstick with the Tiny Tapeout QSPI PMOD (one NOR, two PSRAM).
//   +max_ms=N   end after N ms of simulated time (default: no limit)
// See uart_terminal.sv and qspi_nor.sv for the other plus arguments.
`timescale 1ns / 1ps
`include "board_profile.svh"
module angstrom_tb;
  logic clk12 = 0;
  always #(1.0e9 / 12.0e6 / 2.0) clk12 = ~clk12;

  wire uart_tx, uart_rx, halted, sclk, found;
  wire [1:0] uart_led, unused_led;
  wire [2:0] cs_n;
  tri1 [3:0] dq;
  wire config_cs_n, config_sclk, config_mosi;

  icestick_top board (
      .clk12_i(clk12),
      .rx_i(uart_rx),
      .tx_o(uart_tx),
      .halted_o(halted),
      .uart_led_o(uart_led),
      .unused_led_o(unused_led),
      .sclk_o(sclk),
      .cs_n_o(cs_n),
      .config_miso_i(1'b1),  // the configuration flash (/data) is not modelled
      .config_cs_n_o(config_cs_n),
      .config_sclk_o(config_sclk),
      .config_mosi_o(config_mosi),
      .dq_io(dq)
  );

  qspi_psram psram_a (.cs_n_i(cs_n[0]), .sclk_i(sclk), .dq_io(dq));
  qspi_psram psram_b (.cs_n_i(cs_n[1]), .sclk_i(sclk), .dq_io(dq));
  qspi_nor   nor_flash (.cs_n_i(cs_n[2]), .sclk_i(sclk), .dq_io(dq));

  uart_terminal #(
      .BAUD(`KIANV_BOARD_UART_BAUD)
  ) terminal (
      .rx_i(uart_tx),
      .tx_o(uart_rx),
      .found_o(found)
  );

  task finish_run(input string why);
    $display("");
    $display("%s after %0.3f ms, %0d characters, reads NOR %0d PSRAM %0d, writes %0d", why,
             $realtime / 1.0e6, terminal.received, nor_flash.reads,
             psram_a.reads + psram_b.reads, psram_a.writes + psram_b.writes);
    $finish;
  endtask

  // The CPU stops on a trap in machine mode; let the last character leave the UART first
  initial begin
    wait (halted === 1'b1);
    #(12.0e9 / `KIANV_BOARD_UART_BAUD * 2);
    finish_run("CPU halted");
  end

  initial begin
    wait (found === 1'b1);
    finish_run("Text found");
  end

  // Two short cuts, not taken with +exact:
  // 1. The boot code copies the part of the kernel above 1 MiB from the NOR flash to the same address
  //    in PSRAM, one word at a time. The testbench does it and gives the size as 1 MiB in the header.
  initial if (!$test$plusargs("exact")) begin
    int size;
    wait (nor_flash.loaded);
    size = {nor_flash.mem[24'h70000f], nor_flash.mem[24'h70000e],
            nor_flash.mem[24'h70000d], nor_flash.mem[24'h70000c]};
    if ({nor_flash.mem[24'h700003], nor_flash.mem[24'h700002],
         nor_flash.mem[24'h700001], nor_flash.mem[24'h700000]} == 32'h5641494b &&
        size > 32'h100000 && size <= 32'h400000) begin
      for (int i = 32'h100000; i < size; i++) psram_a.mem[i] = nor_flash.mem[i];
      nor_flash.mem[24'h70000e] = 8'h10;
      nor_flash.mem[24'h70000d] = 8'h00;
      nor_flash.mem[24'h70000c] = 8'h00;
      $display("Kernel above 1 MiB placed in PSRAM (%0d bytes)", size - 32'h100000);
      $fflush();
    end
  end

  // 2. The BIOS waits 1.5 s before its banner, 90 million clocks. Bit 21 of the timer (2.2 s) is set
  //    once the BIOS has read the start time. The timer is stored one bit per row, {compare, time}.
  int timer_reads = 0;
  initial if (!$test$plusargs("exact")) begin
    while (timer_reads < 3) begin
      @(posedge board.system.timer.ready_o);
      if (board.system.paddr == `KIANV_BOARD_MTIME_BASE && board.system.cpu.pc[31:16] == 16'h8000)
        timer_reads = timer_reads + 1;
    end
    @(negedge board.clk iff board.system.timer.phase == 40);
    board.system.timer.timer.mem[21][0] = 1'b1;
  end

  initial begin
    int max_ms;
    if ($value$plusargs("max_ms=%d", max_ms)) begin
      #(max_ms * 1.0e6);
      finish_run("Time limit");
    end
  end
endmodule
