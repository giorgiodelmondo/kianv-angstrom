// SPDX-License-Identifier: Apache-2.0
// 8 MiB QSPI PSRAM: SPI commands 66h, 99h, 35h; QPI commands 0Bh, EBh (read), 02h, 38h (write), F5h.
// The data of a read changes T_CO after the falling edge of the clock.
`timescale 1ns / 1ps
module qspi_psram #(
    parameter realtime T_CO = 5.5
) (
    input wire cs_n_i,
    input wire sclk_i,
    inout wire [3:0] dq_io
);
  localparam int BYTES = 8 * 1024 * 1024;
  bit [7:0] mem[0:BYTES-1];

  bit qpi = 0;
  int clocks = 0;           // rising edges since chip select
  int dummies = 0;
  logic [7:0] cmd;
  logic [23:0] addr;
  bit reading = 0, writing = 0;
  bit low_nibble = 0;
  logic [3:0] high;
  logic drive = 0;
  logic [3:0] out = 0;
  int unsigned reads = 0, writes = 0;  // transactions, for the wave window

  assign dq_io = drive ? out : 4'bz;

  always @(negedge cs_n_i) begin
    clocks = 0;
    reading = 0;
    writing = 0;
    low_nibble = 0;
  end

  always @(posedge cs_n_i) begin
    drive <= 0;
    // A command is complete only if chip select rises after its last bit
    if (!qpi && clocks == 8) begin
      if (cmd == 8'h35) qpi = 1;
      else if (cmd != 8'h66 && cmd != 8'h99) $display("%m: unknown SPI command %h", cmd);
    end else if (qpi && clocks == 2) begin
      if (cmd == 8'hf5) qpi = 0;
    end
  end

  always @(posedge sclk_i) if (!cs_n_i) begin
    if (!qpi) begin
      if (clocks < 8) cmd = {cmd[6:0], dq_io[0]};
    end else if (clocks < 2) cmd = {cmd[3:0], dq_io};
    else if (clocks < 8) begin
      addr = {addr[19:0], dq_io};
      if (clocks == 7) begin
        case (cmd)
          8'h0b: begin reading = 1; dummies = 4; reads = reads + 1; end
          8'heb: begin reading = 1; dummies = 6; reads = reads + 1; end
          8'h02, 8'h38: begin writing = 1; writes = writes + 1; end
          default: $display("%m: unknown QPI command %h", cmd);
        endcase
      end
    end else if (writing) begin
      if (low_nibble) begin
        mem[addr[22:0]] = {high, dq_io};
        addr = addr + 1;
      end else high = dq_io;
      low_nibble = !low_nibble;
    end
    clocks = clocks + 1;
  end

  always @(negedge sclk_i) if (!cs_n_i && reading && clocks >= 8 + dummies) begin
    drive <= #(T_CO) 1;
    out   <= #(T_CO) low_nibble ? mem[addr[22:0]][3:0] : mem[addr[22:0]][7:4];
    if (low_nibble) addr = addr + 1;
    low_nibble = !low_nibble;
  end
endmodule
