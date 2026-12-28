// SPDX-License-Identifier: Apache-2.0
// 8 MiB QSPI NOR flash, read only: SPI command 38h (enter QPI), QPI commands 0Bh, EBh (read),
// C0h (number of dummy clocks) and FFh (leave QPI).
// +image=FILE loads a binary image of 8 MiB (build/pmod-nor.bin of the project),
// +hex=FILE a text file for $readmemh.
`timescale 1ns / 1ps
module qspi_nor #(
    parameter realtime T_CO = 5.5
) (
    input wire cs_n_i,
    input wire sclk_i,
    inout wire [3:0] dq_io
);
  localparam int BYTES = 8 * 1024 * 1024;
  bit [7:0] mem[0:BYTES-1];

  bit loaded = 0;

  bit qpi = 0;
  int clocks = 0;
  int dummies = 2;
  logic [7:0] cmd;
  logic [7:0] parameters;
  logic [23:0] addr;
  bit reading = 0;
  bit low_nibble = 0;
  logic drive = 0;
  logic [3:0] out = 0;
  int unsigned reads = 0;

  assign dq_io = drive ? out : 4'bz;

  initial begin
    string name;
    int file, count;
    if ($value$plusargs("image=%s", name)) begin
      file = $fopen(name, "rb");
      if (file == 0) $fatal(1, "cannot open the image %s", name);
      count = $fread(mem, file);
      $fclose(file);
      $display("NOR: %0d bytes from %s", count, name);
    end else begin
      if (!$value$plusargs("hex=%s", name)) name = "sw/hello.hex";
      $readmemh(name, mem);
      $display("NOR: %s", name);
    end
    $fflush();
    loaded = 1;
  end

  always @(negedge cs_n_i) begin
    clocks = 0;
    reading = 0;
    low_nibble = 0;
  end

  always @(posedge cs_n_i) begin
    drive <= 0;
    if (!qpi && clocks == 8) begin
      if (cmd == 8'h38) qpi = 1;
      else $display("%m: unknown SPI command %h", cmd);
    end else if (qpi && clocks == 2 && cmd == 8'hff) qpi = 0;
    else if (qpi && clocks == 4 && cmd == 8'hc0) dummies = 2 * (parameters[5:4] + 1);
  end

  always @(posedge sclk_i) if (!cs_n_i) begin
    if (!qpi) begin
      if (clocks < 8) cmd = {cmd[6:0], dq_io[0]};
    end else if (clocks < 2) cmd = {cmd[3:0], dq_io};
    else if (cmd == 8'hc0) parameters = {parameters[3:0], dq_io};
    else if (clocks < 8) begin
      addr = {addr[19:0], dq_io};
      if (clocks == 7) begin
        if (cmd == 8'h0b || cmd == 8'heb) begin
          reading = 1;
          reads   = reads + 1;
        end else $display("%m: unknown QPI command %h", cmd);
      end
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
