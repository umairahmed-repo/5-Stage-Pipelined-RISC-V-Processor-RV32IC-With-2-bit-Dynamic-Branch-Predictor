# ============================================================================
# RV32I TEST E: pseudo-random stress (seeded), heavy RAW dependencies
#   - No JALR, no FENCE, no misaligned access. Fits in < 256 words.
#   - Data base x31 = 0 (first instruction). Result k is stored at 0x80 + 4*k.
#   - Ends by writing 0x600D600D to 0x1FC, then spins on jal x0,0.
# ============================================================================
    .text
    .globl _start
_start:
    addi  x31, x0, 0                # DATA base
# ---- random init of x1..x12 ----
    lui   x1, 0x12cc1
    lui   x2, 0xc83ee
    lui   x3, 0x98282
    lui   x4, 0xbd056
    lui   x5, 0xfd4c6
    lui   x6, 0x2faf3
    lui   x7, 0x580f6
    lui   x8, 0xb2ec7
    lui   x9, 0x8b41e
    lui   x10, 0x9eaa8
    lui   x11, 0x5fd4c
    lui   x12, 0x4e931
    nop
    nop
    nop
    addi  x1, x1, 1759
    addi  x2, x2, -703
    addi  x3, x3, -1439
    addi  x4, x4, -1868
    addi  x5, x5, 1389
    addi  x6, x6, -790
    addi  x7, x7, -1930
    addi  x8, x8, 627
    addi  x9, x9, 1595
    addi  x10, x10, 2045
    addi  x11, x11, 1620
    addi  x12, x12, 634
    nop
    nop
    nop
    sw    x0, 0(x31)
    sw    x0, 4(x31)
    sw    x0, 8(x31)
    sw    x0, 12(x31)
    sw    x0, 16(x31)
    sw    x0, 20(x31)
    sw    x0, 24(x31)
    sw    x0, 28(x31)
    sw    x0, 32(x31)
    sw    x0, 36(x31)
    sw    x0, 40(x31)
    sw    x0, 44(x31)
    sw    x0, 48(x31)
    sw    x0, 52(x31)
    sw    x0, 56(x31)
    sw    x0, 60(x31)
# ---- random body (forward-only branches / jal) ----
    lbu   x12, 43(x31)
    sub   x12, x8, x8
    or    x6, x7, x5
    srli  x6, x6, 11
    sra   x10, x10, x6
    beq   x10, x10, E7
    sub   x8, x10, x9
E7:
    ori   x8, x8, 84
    sltu  x5, x8, x4
    jal   x9, E11
    sub   x7, x1, x7
E11:
    addi  x10, x12, -1051
    lui   x11, 0
    sh    x7, 12(x31)
    sb    x12, 38(x31)
    jal   x5, E19
    sltu  x9, x5, x9
    lw    x2, 24(x31)
    ori   x0, x10, -1801
E19:
    lw    x7, 4(x31)
    and   x12, x7, x6
    lbu   x9, 24(x31)
    lh    x7, 8(x31)
    lw    x5, 28(x31)
    lui   x3, 24962
    lbu   x2, 18(x31)
    srai  x12, x2, 26
    auipc x10, 9
    sh    x10, 16(x31)
    bge   x10, x12, E31
    srai  x9, x9, 31
E31:
    lui   x12, 155368
    auipc x6, 903017
    addi  x9, x9, 3
    srl   x5, x0, x9
    srai  x7, x7, 20
    addi  x9, x7, -1219
    sh    x7, 48(x31)
    lb    x9, 4(x31)
    lbu   x9, 40(x31)
    sll   x3, x0, x9
    lb    x2, 14(x31)
    beq   x2, x10, E44
    ori   x9, x9, -951
E44:
    lb    x10, 27(x31)
    bge   x10, x9, E47
    ori   x4, x4, -2
E47:
    and   x10, x10, x10
    add   x9, x9, x11
    or    x7, x7, x9
    sw    x7, 48(x31)
    auipc x12, 2
    add   x4, x12, x5
    auipc x2, 145468
    srl   x1, x10, x0
    ori   x4, x4, 1186
    or    x10, x11, x10
    jal   x10, E61
    jal   x6, E60
    or    x9, x1, x9
E60:
    addi  x9, x9, 1409
E61:
    slt   x5, x5, x4
    lh    x8, 20(x31)
    addi  x1, x1, 1630
    lui   x11, 14
    bge   x11, x5, E68
    ori   x2, x1, -1856
    auipc x11, 776086
E68:
    srli  x10, x10, 14
    bne   x4, x10, E73
    sh    x3, 4(x31)
    andi  x8, x3, 0
    blt   x4, x8, E76
E73:
    jal   x10, E75
    addi  x1, x10, -2
E75:
    sll   x11, x11, x11
E76:
    sw    x11, 40(x31)
    jal   x4, E81
    or    x10, x10, x10
    sll   x4, x4, x4
    beq   x4, x10, E82
E81:
    sw    x4, 60(x31)
E82:
    xor   x7, x6, x7
    sw    x7, 36(x31)
    bne   x7, x11, E87
    sll   x9, x6, x7
    sub   x5, x5, x5
E87:
    beq   x5, x10, E90
    ori   x2, x5, 976
    sub   x8, x8, x2
E90:
    addi  x6, x12, 493
    or    x3, x5, x6
    bne   x3, x3, E95
    lh    x11, 50(x31)
    or    x4, x4, x2
E95:
    lb    x8, 28(x31)
    sw    x8, 20(x31)
    srl   x2, x2, x8
    lb    x2, 25(x31)
    sh    x3, 32(x31)
    auipc x3, 469917
    xori  x9, x7, 0
    srli  x5, x5, 9
    sub   x5, x6, x5
    sub   x9, x5, x9
    or    x8, x9, x8
    lb    x12, 30(x31)
    bne   x12, x12, E109
    auipc x8, 739492
E109:
    add   x3, x3, x3
    lb    x10, 51(x31)
    bne   x3, x10, E115
    beq   x10, x10, E115
    bgeu  x10, x10, E117
    or    x2, x0, x2
E115:
    bltu  x2, x10, E119
    jal   x7, E120
E117:
    sb    x5, 29(x31)
    sll   x7, x7, x7
E119:
    lb    x1, 57(x31)
E120:
    sub   x6, x5, x7
    lb    x10, 21(x31)
    sb    x10, 53(x31)
    jal   x4, E127
    lui   x1, 14
    jal   x10, E129
    bgeu  x10, x1, E128
E127:
    ori   x6, x6, -1459
E128:
    and   x7, x7, x5
E129:
    ori   x7, x4, -1469
    addi  x6, x6, 2
    srai  x8, x9, 26
    slli  x11, x11, 11
    bge   x6, x8, E137
    sb    x8, 33(x31)
    addi  x9, x11, -8
    srli  x8, x8, 6
E137:
    lh    x11, 48(x31)
    lui   x12, 836498
    ori   x8, x5, -3
    sb    x8, 2(x31)
    sh    x7, 54(x31)
    lui   x7, 7
    srl   x6, x6, x6
    or    x12, x12, x12
    sw    x10, 16(x31)
    beq   x12, x6, E150
    bgeu  x8, x12, E150
    xor   x10, x10, x10
    sra   x1, x10, x1
E150:
    nop
    nop
    nop
    sw   x1, 128(x31)
    sw   x2, 132(x31)
    sw   x3, 136(x31)
    sw   x4, 140(x31)
    sw   x5, 144(x31)
    sw   x6, 148(x31)
    sw   x7, 152(x31)
    sw   x8, 156(x31)
    sw   x9, 160(x31)
    sw   x10, 164(x31)
    sw   x11, 168(x31)
    sw   x12, 172(x31)

# ---- end marker ----
    lui   x3, 0x600D6
    nop
    nop
    nop
    addi  x3, x3, 0x00D
    nop
    nop
    nop
    sw    x3, 508(x31)
    nop
    nop
    nop
end: jal x0, end
