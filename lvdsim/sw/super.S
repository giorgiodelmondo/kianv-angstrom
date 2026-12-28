# SPDX-License-Identifier: Apache-2.0
# Small supervisor program in place of the Linux kernel: it runs behind the project's own boot code
# and BIOS (build.sh bios packs them), prints through SBI calls, switches on Sv32 with large
# pages and uses the MUL and AMO instructions that the BIOS emulates.
    .option norvc
    .option norelax
    .text
    .globl _start
_start:
    mv   s0, a1                     # device tree
    la   a0, text_hello
    jal  puts

    # Root page table at 0x80400000: 4 MiB pages, VA 0x40000000 and 0x80000000 -> PA 0x80000000
    li   t0, 0x80400000
    li   t1, 1024
    mv   t2, t0
1:  sw   zero, 0(t2)
    addi t2, t2, 4
    addi t1, t1, -1
    bnez t1, 1b
    li   t1, (0x80000000 >> 12 << 10) | 0xcf
    li   t2, 0x80400400             # entry 256
    sw   t1, 0(t2)
    li   t2, 0x80400800             # entries 512 to 515: all the 16 MiB
    li   t3, 4
2:  sw   t1, 0(t2)
    li   t4, 0x400000 >> 12 << 10
    add  t1, t1, t4
    addi t2, t2, 4
    addi t3, t3, -1
    bnez t3, 2b
    li   t1, 0x80000000 | (0x80400000 >> 12)
    csrw satp, t1
    sfence.vma

    # Write through one address, read through the other
    li   t0, 0x40200000
    li   t1, 0x600dcafe
    sw   t1, 0(t0)
    li   t0, 0x80200000
    lw   t2, 0(t0)
    bne  t1, t2, bad
    la   a0, text_sv32
    jal  puts

    li   t0, 1234
    li   t1, 5678
    mul  t2, t0, t1
    li   t3, 7006652
    bne  t2, t3, bad
    li   t0, 0x80200000
    li   t1, 2
    amoadd.w t2, t1, (t0)
    lw   t3, 0(t0)
    li   t4, 0x600dcb00
    bne  t3, t4, bad
    la   a0, text_emulated
    jal  puts

    lw   t0, 0(s0)                  # magic number of the device tree
    li   t1, 0xedfe0dd0
    la   a0, text_tree
    bne  t0, t1, bad
    jal  puts
    la   a0, text_done
    jal  puts
1:  j    1b

bad:
    la   a0, text_bad
    jal  puts
1:  j    1b

puts:
    mv   s1, a0
    mv   s2, ra
1:  lbu  a0, 0(s1)
    beqz a0, 2f
    li   a7, 1                      # SBI console putchar
    ecall
    addi s1, s1, 1
    j    1b
2:  jr   s2

text_hello:    .asciz "Supervisor mode, code in NOR\n"
text_sv32:     .asciz "Sv32 page table ok\n"
text_emulated: .asciz "MUL and AMOADD (BIOS) ok\n"
text_tree:     .asciz "Device tree ok\n"
text_done:     .asciz "All tests passed\n"
text_bad:      .asciz "FAILED\n"
    .balign 4
