# ============================================================================
# RV32I TEST G: looped random stress to exercise a TRAINED branch predictor
#   A random body (loads, stores, ALU, forward branches, JAL) is repeated 8 times,
#   so the same branches see changing outcomes while the predictor learns.
#   Results must match no matter what the predictor does.
#   No JALR/FENCE, aligned accesses only. Data base x31 = 0. Results at 0x80+4k, marker 0x1FC.
# ============================================================================
    .text
    .globl _start
_start:
    addi  x31, x0, 0                # DATA base
    lui   x1, 0x5df5b
    lui   x2, 0x3db17
    lui   x3, 0xe9551
    lui   x4, 0xc878f
    lui   x5, 0xa4c5f
    lui   x6, 0xc54d
    lui   x7, 0x8af89
    lui   x8, 0x13a04
    lui   x9, 0x27c54
    lui   x10, 0x77ff
    lui   x11, 0xde393
    lui   x12, 0x70ba
    nop
    nop
    nop
    addi  x1, x1, 950
    addi  x2, x2, -1522
    addi  x3, x3, 1302
    addi  x4, x4, -425
    addi  x5, x5, 142
    addi  x6, x6, 2041
    addi  x7, x7, 1628
    addi  x8, x8, 178
    addi  x9, x9, -1731
    addi  x10, x10, -461
    addi  x11, x11, 1328
    addi  x12, x12, -178
    nop
    nop
    nop
    sw    x0, 0(x31)               # clear scratch
    sw    x0, 4(x31)               # clear scratch
    sw    x0, 8(x31)               # clear scratch
    sw    x0, 12(x31)               # clear scratch
    sw    x0, 16(x31)               # clear scratch
    sw    x0, 20(x31)               # clear scratch
    sw    x0, 24(x31)               # clear scratch
    sw    x0, 28(x31)               # clear scratch
    sw    x0, 32(x31)               # clear scratch
    sw    x0, 36(x31)               # clear scratch
    sw    x0, 40(x31)               # clear scratch
    sw    x0, 44(x31)               # clear scratch
    sw    x0, 48(x31)               # clear scratch
    sw    x0, 52(x31)               # clear scratch
    sw    x0, 56(x31)               # clear scratch
    sw    x0, 60(x31)               # clear scratch
    addi  x30, x0, 8                # pass counter
    nop
    nop
    nop
loop:
    srai  x4, x2, 3
    add   x10, x0, x10
    sb    x10, 55(x31)
    andi  x5, x5, 1973
    lbu   x12, 20(x31)
    add   x2, x8, x12
    srli  x6, x6, 25
    xor   x12, x6, x30
    add   x10, x7, x30
    jal   x1, G13
    sll   x10, x10, x1
    bne   x1, x10, G13
    sb    x11, 59(x31)
G13:
    lbu   x6, 43(x31)
    lhu   x6, 14(x31)
    blt   x6, x6, G18
    sll   x1, x6, x6
    sub   x11, x1, x11
G18:
    lb    x9, 43(x31)
    lbu   x12, 56(x31)
    jal   x9, G22
    addi  x4, x10, -255
G22:
    sub   x3, x4, x4
    bltu  x9, x4, G25
    bne   x4, x4, G28
G25:
    sub   x7, x12, x7
    sub   x1, x1, x30
    beq   x1, x1, G31
G28:
    blt   x1, x1, G32
    xori  x9, x3, 1718
    bne   x9, x3, G33
G31:
    add   x10, x3, x10
G32:
    ori   x12, x7, 2
G33:
    sw    x12, 32(x31)
    bge   x12, x11, G37
    sb    x9, 16(x31)
    jal   x6, G38
G37:
    bltu  x10, x12, G40
G38:
    sb    x7, 1(x31)
    add   x5, x6, x8
G40:
    bge   x5, x12, G43
    slt   x6, x6, x5
    sw    x6, 24(x31)
G43:
    and   x11, x11, x8
    blt   x6, x12, G48
    sb    x6, 15(x31)
    bgeu  x11, x3, G49
    blt   x5, x0, G49
G48:
    or    x4, x4, x11
G49:
    lh    x8, 52(x31)
    lw    x10, 24(x31)
    jal   x8, G52
G52:
    addi  x30, x30, -1
    bne   x30, x0, loop             # loop-back branch (taken 7x, then exit)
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
