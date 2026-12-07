# ============================================================================
# RV32I TEST B: branches (BEQ BNE BLT BGE BLTU BGEU), JAL, JALR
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
# ---- operand setup: x7=5, x8=-3, x9=5 ----
    addi  x7, x0, 5
    addi  x8, x0, -3
    addi  x9, x0, 5
# Taken tests expect 0 (wrong path must not commit); not-taken tests expect 2 (fall-through must run)
    addi  x4, x0, 0
    addi  x5, x0, 0
    addi  x10, x0, 0
    addi  x11, x0, 0
    addi  x12, x0, 0
    addi  x13, x0, 0
    addi  x14, x0, 0
    addi  x15, x0, 0
    addi  x16, x0, 0
    addi  x17, x0, 0
    addi  x18, x0, 0
    addi  x19, x0, 0
    addi  x20, x0, 0
    addi  x21, x0, 0
    addi  x22, x0, 0
    addi  x23, x0, 0
    addi  x24, x0, 0
    addi  x25, x0, 0
    addi  x28, x0, 0
    addi  x29, x0, 0
    nop
    nop
    nop
    beq   x7, x9, br0
    addi  x10, x0, 0x11            # wrong path
    addi  x10, x0, 0x22            # wrong path
br0:
    beq   x7, x8, br1
    addi  x11, x0, 2               # fall-through
br1:
    bne   x7, x8, br2
    addi  x12, x0, 0x11            # wrong path
    addi  x12, x0, 0x22            # wrong path
br2:
    bne   x7, x9, br3
    addi  x13, x0, 2               # fall-through
br3:
    blt   x8, x7, br4
    addi  x14, x0, 0x11            # wrong path
    addi  x14, x0, 0x22            # wrong path
br4:
    blt   x7, x8, br5
    addi  x15, x0, 2               # fall-through
br5:
    bge   x7, x8, br6
    addi  x16, x0, 0x11            # wrong path
    addi  x16, x0, 0x22            # wrong path
br6:
    bge   x8, x7, br7
    addi  x17, x0, 2               # fall-through
br7:
    bltu  x7, x8, br8
    addi  x18, x0, 0x11            # wrong path
    addi  x18, x0, 0x22            # wrong path
br8:
    bltu  x8, x7, br9
    addi  x19, x0, 2               # fall-through
br9:
    bgeu  x8, x7, br10
    addi  x20, x0, 0x11            # wrong path
    addi  x20, x0, 0x22            # wrong path
br10:
    bgeu  x7, x8, br11
    addi  x21, x0, 2               # fall-through
br11:
    bge   x7, x9, br12
    addi  x22, x0, 0x11            # wrong path
    addi  x22, x0, 0x22            # wrong path
br12:
    blt   x7, x9, br13
    addi  x23, x0, 2               # fall-through
br13:
    # backward-branch loop: x2 = 4+3+2+1
    addi  x1, x0, 4
    addi  x2, x0, 0
    nop
    nop
    nop
loop:
    add   x2, x2, x1
    addi  x1, x1, -1
    nop
    nop
    nop
    bne   x1, x0, loop
    # JAL
    jal   x24, jl1                 # link = PC+4
    addi  x25, x0, 0x11            # wrong path
    addi  x25, x0, 0x22            # wrong path
jl1:
    jal   x0, jl2                  # no link
    addi  x25, x0, 0x33            # wrong path
jl2:
    # JALR (target built with AUIPC + ADDI, numeric offset = target - AUIPC pc)
ja1:
    auipc x26, 0
    nop
    nop
    nop
    addi  x26, x26, 44
    nop
    nop
    nop
    jalr  x27, 0(x26)              # link
    addi  x28, x0, 0x11            # wrong path
    addi  x28, x0, 0x22            # wrong path
JR1:
ja2:
    auipc x26, 0
    nop
    nop
    nop
    addi  x26, x26, 45
    nop
    nop
    nop
    jalr  x0, 0(x26)               # target+1: LSB must be cleared
    addi  x29, x0, 0x11            # wrong path
    addi  x29, x0, 0x22            # wrong path
JR2:
ja3:
    auipc x26, 0
    nop
    nop
    nop
    addi  x26, x26, 36
    nop
    nop
    nop
    jalr  x30, 8(x26)              # target = x26 + 8 = JR3
JR3a:
    addi  x4, x0, 0x11             # wrong path
    addi  x4, x0, 0x22             # wrong path
JR3:
ja4:
    auipc x6, 0
    nop
    nop
    nop
    addi  x6, x6, 44
    nop
    nop
    nop
    jalr  x6, 0(x6)                # rd == rs1
    addi  x5, x0, 0x11             # wrong path
    addi  x5, x0, 0x22             # wrong path
JR4:
    nop
    nop
    nop
    sw   x1, 128(x31)
    sw   x2, 132(x31)
    sw   x4, 136(x31)
    sw   x5, 140(x31)
    sw   x6, 144(x31)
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
