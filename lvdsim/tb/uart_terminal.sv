// SPDX-License-Identifier: Apache-2.0
// The serial console: prints what the board sends (also to uart.txt) and types a line.
//   +type=TEXT      typed, with Return, when the board has printed the prompt "# "
//   +type_gap_us=N  pause after each typed character (default 30; Linux polls the UART, use 30000)
//   +until=TEXT     sets found_o when the board has printed TEXT
`timescale 1ns / 1ps
module uart_terminal #(
    parameter integer BAUD = 115200
) (
    input  wire  rx_i,
    output logic tx_o,
    output logic found_o
);
  localparam realtime BIT = 1.0e9 / BAUD;

  byte unsigned ch;       // last character received
  int unsigned received = 0;
  bit prompt = 0;
  int log;

  initial log = $fopen("uart.txt", "w");

  string until_text;
  bit has_until = 0;
  int matched = 0;
  initial begin
    found_o = 0;
    has_until = $value$plusargs("until=%s", until_text);
  end

  byte unsigned previous = 0;
  initial forever begin
    @(negedge rx_i);
    #(BIT * 1.5);
    for (int i = 0; i < 8; i++) begin
      ch[i] = rx_i;
      #(BIT);
    end
    if (ch != 8'h0d) begin
      $write("%c", ch);
      $fwrite(log, "%c", ch);
      $fflush();
    end
    if (previous == "#" && ch == " ") prompt = 1;
    if (has_until) begin
      if (ch == until_text.getc(matched)) matched = matched + 1;
      else matched = (ch == until_text.getc(0)) ? 1 : 0;
      if (matched == until_text.len()) begin
        found_o = 1;
        matched = 0;
      end
    end
    previous = ch;
    received = received + 1;
  end

  task send(input byte unsigned data);
    tx_o = 0;
    #(BIT);
    for (int i = 0; i < 8; i++) begin
      tx_o = data[i];
      #(BIT);
    end
    tx_o = 1;
    #(BIT);
  endtask

  initial begin
    string text;
    int gap;
    tx_o = 1;
    if ($value$plusargs("type=%s", text)) begin
      if (!$value$plusargs("type_gap_us=%d", gap)) gap = 30;
      wait (prompt);
      for (int i = 0; i <= text.len(); i++) begin
        #(gap * 1000.0);
        send(i < text.len() ? text.getc(i) : 8'h0d);
      end
    end
  end
endmodule
