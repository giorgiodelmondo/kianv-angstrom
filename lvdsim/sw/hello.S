# SPDX-License-Identifier: Apache-2.0
# Test program for the simulation of KianV Angstroem, machine mode, RV32I.
# It runs from the reset address in the NOR flash, tests both PSRAM chips, runs a routine from
# PSRAM, reads the timer, echoes one line typed on the console and stops the CPU.
# Build with build.sh; hello.hex is the result.

    .equ UART,  0x10000000
    .equ MTIME, 0x0200bff8
    .equ RAM_A, 0x80100000
    .equ RAM_B, 0x80900000
    .equ STACK, 0x80010000

    .option norvc
    .option norelax
    .text
    .globl _start
_start:
    li   sp, STACK
    la   a0, text_hello
    jal  puts

    # Words, half words and bytes in both PSRAM chips
    la   a0, text_a
    li   a1, RAM_A
    jal  test_ram
    la   a0, text_b
    li   a1, RAM_B
    jal  test_ram

    # Copy the routine to PSRAM and call it there
    la   t0, primes
    la   t1, primes_end
    li   t2, RAM_A
1:  lw   t3, 0(t0)
    sw   t3, 0(t2)
    addi t0, t0, 4
    addi t2, t2, 4
    bltu t0, t1, 1b
    fence.i
    la   a0, text_primes
    jal  puts
    li   a0, 100
    li   t0, RAM_A
    jalr ra, 0(t0)
    jal  put_hex
    jal  newline

    la   a0, text_time
    jal  puts
    li   t0, MTIME
    lw   a0, 0(t0)
    jal  put_hex
    jal  newline

    # One line from the console; without a line the program ends after about 2 ms
    la   a0, text_prompt
    jal  puts
    li   s2, UART
    li   t0, MTIME
    lw   s3, 0(t0)
    li   s4, 2000
    li   s5, 0x80200000
    mv   s6, s5
read_line:
    lbu  t0, 20(s2)
    andi t0, t0, 1
    bnez t0, 2f
    bne  s5, s6, read_line          # a line has begun: wait for its end
    li   t0, MTIME
    lw   t1, 0(t0)
    sub  t1, t1, s3
    bltu t1, s4, read_line
    j    line_end
2:  lbu  t0, 0(s2)
    li   t1, 13
    beq  t0, t1, line_end
    sb   t0, 0(s5)
    addi s5, s5, 1
    j    read_line
line_end:
    sb   zero, 0(s5)
    jal  newline
    beq  s5, s6, 3f
    la   a0, text_typed
    jal  puts
    mv   a0, s6
    jal  puts
    jal  newline
3:  la   a0, text_done
    jal  puts
4:  lbu  t0, 20(s2)                 # wait for the last character
    andi t0, t0, 0x40
    beqz t0, 4b
    ebreak                          # not decoded: a trap in machine mode stops the CPU

# a0 = name, a1 = address
test_ram:
    addi sp, sp, -16
    sw   ra, 12(sp)
    sw   a1, 8(sp)
    jal  puts
    lw   a1, 8(sp)
    li   t0, 64                     # 64 words: more than a cache line
    mv   t1, a1
    li   t2, 0x12345678
1:  sw   t2, 0(t1)
    slli t3, t2, 1
    xor  t2, t2, t3
    addi t2, t2, 0x55
    addi t1, t1, 4
    addi t0, t0, -1
    bnez t0, 1b
    li   t0, 64
    mv   t1, a1
    li   t2, 0x12345678
2:  lw   t4, 0(t1)
    bne  t4, t2, 9f
    slli t3, t2, 1
    xor  t2, t2, t3
    addi t2, t2, 0x55
    addi t1, t1, 4
    addi t0, t0, -1
    bnez t0, 2b
    li   t0, 0xa1b2
    sh   t0, 2(a1)
    li   t0, 0xc3
    sb   t0, 1(a1)
    li   t0, 0xd4
    sb   t0, 0(a1)
    lw   t1, 0(a1)
    li   t0, 0xa1b2c3d4
    bne  t0, t1, 9f
    lh   t1, 2(a1)
    li   t0, 0xffffa1b2
    bne  t0, t1, 9f
    la   a0, text_ok
    j    8f
9:  la   a0, text_bad
8:  jal  puts
    lw   ra, 12(sp)
    addi sp, sp, 16
    ret

puts:
    li   t0, UART
1:  lbu  t1, 0(a0)
    beqz t1, 3f
2:  lbu  t2, 20(t0)
    andi t2, t2, 0x20
    beqz t2, 2b
    sb   t1, 0(t0)
    addi a0, a0, 1
    j    1b
3:  ret

newline:
    la   a0, text_newline
    j    puts

put_hex:
    li   t0, UART
    li   t3, 28
1:  srl  t1, a0, t3
    andi t1, t1, 15
    addi t1, t1, '0'
    li   t2, '9' + 1
    bltu t1, t2, 2f
    addi t1, t1, 'a' - '0' - 10
2:  lbu  t2, 20(t0)
    andi t2, t2, 0x20
    beqz t2, 2b
    sb   t1, 0(t0)
    addi t3, t3, -4
    bgez t3, 1b
    ret

# Position independent: number of primes below a0, by trial division with subtractions
    .balign 4
primes:
    li   t0, 2
    li   t1, 0
1:  bgeu t0, a0, 6f
    li   t2, 2
2:  bgeu t2, t0, 4f
    mv   t3, t0
3:  bltu t3, t2, 5f
    sub  t3, t3, t2
    j    3b
5:  beqz t3, 7f
    addi t2, t2, 1
    # stop at divisor 11: enough for numbers below 121
    li   t4, 11
    bltu t2, t4, 2b
4:  addi t1, t1, 1
7:  addi t0, t0, 1
    j    1b
6:  mv   a0, t1
    ret
primes_end:

text_hello:   .asciz "\nHello from KianV Angstrom\n"
text_a:       .asciz "PSRAM A "
text_b:       .asciz "PSRAM B "
text_ok:      .asciz "ok\n"
text_bad:     .asciz "FAILED\n"
text_primes:  .asciz "Primes below 100, code in PSRAM: 0x"
text_time:    .asciz "Timer 0x"
text_prompt:  .asciz "# "
text_typed:   .asciz "You typed: "
text_done:    .asciz "Done\n"
text_newline: .asciz "\n"
    .balign 4
