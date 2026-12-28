// SPDX-License-Identifier: Apache-2.0
// Behavioural model of the iCE40 PLL, only what icestick_top uses (SIMPLE feedback).
`timescale 1ns / 1ps
module SB_PLL40_CORE #(
    parameter FEEDBACK_PATH = "SIMPLE",
    parameter [3:0] DIVR = 0,
    parameter [6:0] DIVF = 0,
    parameter [2:0] DIVQ = 0,
    parameter [2:0] FILTER_RANGE = 0
) (
    input  logic REFERENCECLK,
    output logic PLLOUTGLOBAL,
    output logic LOCK,
    input  logic RESETB,
    input  logic BYPASS
);
  realtime last, half;
  int edges = 0;

  initial begin
    PLLOUTGLOBAL = 0;
    LOCK = 0;
  end

  // Measure the reference clock, then run freely
  always @(posedge REFERENCECLK) if (edges < 8) begin
    half  = ($realtime - last) * (DIVR + 1) * (1 << DIVQ) / (DIVF + 1) / 2.0;
    last  = $realtime;
    edges = edges + 1;
  end

  initial begin
    wait (edges == 4);
    forever #(half) PLLOUTGLOBAL = ~PLLOUTGLOBAL;
  end

  initial begin
    wait (edges == 8);
    LOCK = 1;
  end
endmodule
