# ============================================================================
# RV32I TEST A: LUI/AUIPC, all ALU ops, all loads/stores
#   - Hazard-free: no instruction uses a result from the previous 3 instructions.
#   - Fits in < 256 words (1 KB instruction memory).
#   - Data base x31 (first instruction below) = 0x0 -> data RAM offsets
#     0x000..0x1FF are used. Change that one line if your data RAM is elsewhere.
#   - Result k is stored at DATA + 0x80 + 4*k (see expected file for the map).
#   - Finishes by writing 0x600D600D to DATA+0x1FC, then spins on jal x0,0.
# ============================================================================
    .text
    .globl _start
_start:
    addi  x31, x0, 0                # DATA base
# ---- operand setup ----
    lui   x1, 0x80000
    lui   x2, 0x80000
    lui   x6, 0xA1B2C
    addi  x3, x0, 4
    addi  x4, x0, 33                # shift 33 -> low 5 bits = 1
    addi  x5, x0, -1
    addi  x7, x0, 5
    addi  x8, x0, -3
    addi  x9, x0, 5
    addi  x1, x1, 1                 # 0x80000001
    addi  x2, x2, -1                # 0x7FFFFFFF
    addi  x6, x6, 0x3D4             # 0xA1B2C3D4
    nop
    nop
    nop
    nop

# ---- LUI AUIPC, x0 write ignored ----
    lui   x10, 0x12345
    lui   x11, 0xFFFFF
    auipc x12, 0
    auipc x13, 1
    addi  x0, x6, 5                # must be ignored
    nop
    nop
    nop
    add   x14, x0, x0              # must read 0
    nop
    nop
    nop
    sw   x10, 128(x31)
    sw   x11, 132(x31)
    sw   x12, 136(x31)
    sw   x13, 140(x31)
    sw   x14, 144(x31)

# ---- OP-IMM ----
    addi  x10, x1, 100
    addi  x11, x2, 1
    addi  x12, x0, -2048
    addi  x13, x0, 2047
    slti  x14, x1, 0
    slti  x15, x2, 0
    slti  x16, x7, 5
    sltiu x17, x5, -1
    sltiu x18, x0, -1
    sltiu x19, x7, 6
    xori  x20, x6, -1
    xori  x21, x6, 0x555
    ori   x22, x6, 0x700
    andi  x23, x6, 0x0FF
    andi  x24, x5, -256
    slli  x25, x6, 4
    slli  x26, x6, 31
    srli  x27, x1, 4
    srai  x28, x1, 4
    srli  x29, x1, 31
    srai  x30, x1, 31
    nop
    nop
    nop
    sw   x10, 148(x31)
    sw   x11, 152(x31)
    sw   x12, 156(x31)
    sw   x13, 160(x31)
    sw   x14, 164(x31)
    sw   x15, 168(x31)
    sw   x16, 172(x31)
    sw   x17, 176(x31)
    sw   x18, 180(x31)
    sw   x19, 184(x31)
    sw   x20, 188(x31)
    sw   x21, 192(x31)
    sw   x22, 196(x31)
    sw   x23, 200(x31)
    sw   x24, 204(x31)
    sw   x25, 208(x31)
    sw   x26, 212(x31)
    sw   x27, 216(x31)
    sw   x28, 220(x31)
    sw   x29, 224(x31)
    sw   x30, 228(x31)

# ---- OP ----
    add   x10, x1, x2
    sub   x11, x1, x2
    sub   x12, x2, x1
    sll   x13, x1, x3
    sll   x14, x1, x4
    sll   x15, x2, x3
    slt   x16, x1, x2
    slt   x17, x2, x1
    sltu  x18, x1, x2
    sltu  x19, x2, x1
    xor   x20, x1, x2
    srl   x21, x1, x3
    srl   x22, x1, x4
    sra   x23, x1, x3
    sra   x24, x1, x4
    or    x25, x1, x2
    and   x26, x1, x2
    sra   x27, x2, x3
    sub   x28, x0, x2
    add   x29, x5, x5
    sltu  x30, x0, x2
    nop
    nop
    nop
    sw   x10, 232(x31)
    sw   x11, 236(x31)
    sw   x12, 240(x31)
    sw   x13, 244(x31)
    sw   x14, 248(x31)
    sw   x15, 252(x31)
    sw   x16, 256(x31)
    sw   x17, 260(x31)
    sw   x18, 264(x31)
    sw   x19, 268(x31)
    sw   x20, 272(x31)
    sw   x21, 276(x31)
    sw   x22, 280(x31)
    sw   x23, 284(x31)
    sw   x24, 288(x31)
    sw   x25, 292(x31)
    sw   x26, 296(x31)
    sw   x27, 300(x31)
    sw   x28, 304(x31)
    sw   x29, 308(x31)
    sw   x30, 312(x31)

# ---- STORES then LOADS (scratch at DATA+0x00..0x3F) ----
    srli  x10, x6, 8
    srli  x11, x6, 16
    srli  x12, x6, 24
    addi  x13, x0, 0x7F
    addi  x14, x31, 0x40         # x14 = DATA+0x40 (for negative offset)
    nop
    nop
    nop
    sw    x0, 4(x31)               # pre-clear
    sw    x0, 8(x31)               # pre-clear
    sw    x0, 12(x31)               # pre-clear
    sw    x0, 32(x31)               # pre-clear
    sw    x6, 0(x31)
    sh    x6, 4(x31)                 # low half of word @4
    sh    x6, 10(x31)                # high half of word @8
    sb    x6, 12(x31)                # byte lane 0 of word @12
    sb    x6, 15(x31)                # byte lane 3 of word @12
    sb    x6, 16(x31)
    sb    x10, 17(x31)
    sb    x11, 18(x31)
    sb    x12, 19(x31)
    sb    x13, 32(x31)
    sh    x13, 34(x31)
    sw    x6, -4(x14)                # -> DATA+0x3C
    sw    x6, 48(x31)
    sw    x0, 48(x31)                # overwrite with 0
    nop
    nop
    nop
    lw    x15, 0(x31)
    lh    x16, 0(x31)
    lhu   x17, 0(x31)
    lh    x18, 2(x31)
    lhu   x19, 2(x31)
    lb    x20, 0(x31)
    lbu   x21, 0(x31)
    lb    x22, 1(x31)
    lbu   x23, 1(x31)
    lb    x24, 2(x31)
    lbu   x25, 2(x31)
    lb    x26, 3(x31)
    lbu   x27, 3(x31)
    lw    x28, 4(x31)
    lw    x29, 8(x31)
    lw    x30, 12(x31)
    nop
    nop
    nop
    sw   x15, 316(x31)
    sw   x16, 320(x31)
    sw   x17, 324(x31)
    sw   x18, 328(x31)
    sw   x19, 332(x31)
    sw   x20, 336(x31)
    sw   x21, 340(x31)
    sw   x22, 344(x31)
    sw   x23, 348(x31)
    sw   x24, 352(x31)
    sw   x25, 356(x31)
    sw   x26, 360(x31)
    sw   x27, 364(x31)
    sw   x28, 368(x31)
    sw   x29, 372(x31)
    sw   x30, 376(x31)
    lw    x1, 16(x31)
    lb    x2, 32(x31)
    lh    x3, 34(x31)
    lw    x4, -4(x14)
    lw    x5, 48(x31)
    lhu   x10, 34(x31)
    lbu   x11, 32(x31)
    lw    x12, 32(x31)
    lw    x0, 0(x31)                 # load into x0 must be ignored
    nop
    nop
    nop
    add   x13, x0, x0                # must read 0
    nop
    nop
    nop
    sw   x1, 380(x31)
    sw   x2, 384(x31)
    sw   x3, 388(x31)
    sw   x4, 392(x31)
    sw   x5, 396(x31)
    sw   x10, 400(x31)
    sw   x11, 404(x31)
    sw   x12, 408(x31)
    sw   x13, 412(x31)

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
