# ============================================================================
# RV32I TEST C: data hazards (forwarding, load-use, store/load dependencies)
#   - No JALR, no FENCE, no misaligned access. Fits in < 256 words.
#   - Data base x31 = 0 (first instruction). Result k is stored at 0x80 + 4*k.
#   - Ends by writing 0x600D600D to 0x1FC, then spins on jal x0,0.
# ============================================================================
    .text
    .globl _start
_start:
    addi  x31, x0, 0                # DATA base
# ---- F: ALU forwarding (distances 1..4, rs1/rs2, WAW, same-reg chains) ----
    addi x1, x0, 100
    addi x2, x1, 1       # rs1 d1
    addi x3, x1, 2       # rs1 d2
    addi x4, x1, 3       # rs1 d3
    addi x5, x1, 4       # rs1 d4 (reg file)
    addi x6, x0, 7
    addi x7, x0, 9
    add  x8, x7, x6     # rs1 d1, rs2 d2
    sub  x9, x6, x7     # rs1 d3, rs2 d2
    add  x10, x9, x9    # both d1
    add  x11, x10, x9   # rs1 d1, rs2 d2
    add  x12, x11, x10  # chain
    addi x14, x0, 5
    add  x14, x14, x14  # same-reg chain
    add  x14, x14, x14
    add  x14, x14, x14  # = 40
    addi x15, x0, 1
    addi x15, x0, 2       # WAW
    add  x16, x15, x0     # must see 2
    addi x17, x0, 3
    addi x17, x0, 4       # WAW
    addi x17, x17, 1      # = 5
    sub  x18, x0, x17     # rs2 d1
    slt  x19, x18, x17    # rs1 d1, rs2 d2
    xor  x20, x19, x18    # rs1 d1, rs2 d2
    sw   x1, 128(x31)
    sw   x2, 132(x31)
    sw   x3, 136(x31)
    sw   x4, 140(x31)
    sw   x5, 144(x31)
    sw   x8, 148(x31)
    sw   x9, 152(x31)
    sw   x10, 156(x31)
    sw   x11, 160(x31)
    sw   x12, 164(x31)
    sw   x14, 168(x31)
    sw   x16, 172(x31)
    sw   x17, 176(x31)
    sw   x18, 180(x31)
    sw   x19, 184(x31)
    sw   x20, 188(x31)

# ---- M: loads/stores with data & address dependencies, load-use d1/d2/d3 ----
    addi x1, x0, 0x55
    sw   x1, 0(x31)         # store data d1
    addi x2, x0, 0x66
    nop
    sw   x2, 4(x31)         # store data d2
    addi x3, x0, 0x77
    nop
    nop
    sw   x3, 8(x31)         # store data d3
    lw   x3, 0(x31)         # store->load
    add  x4, x3, x3         # load-use d1 (0xAA)
    lw   x5, 4(x31)
    nop
    add  x6, x5, x5         # load-use d2 (0xCC)
    lw   x7, 0(x31)
    nop
    nop
    add  x8, x7, x7         # load-use d3 (0xAA)
    lw   x9, 4(x31)
    sw   x9, 12(x31)        # load -> store data d1
    lw   x10, 12(x31)       # store -> load same addr, back-to-back
    lw   x11, 0(x31)
    addi x12, x11, 1        # load-use (I-type)
    lw   x13, 0(x31)
    sub  x14, x0, x13        # load-use on rs2
    sw   x1, 16(x31)
    lw   x15, 16(x31)       # store -> load same addr, back-to-back
    sw   x2, 0x20(x31)
    addi x17, x31, 0x20     # address from ALU
    lw   x18, 0(x17)         # load address d1 from ALU
    addi x20, x0, 0x30
    sw   x20, 0x24(x31)
    lw   x21, 0x24(x31)
    add  x21, x21, x31       # load-use d1
    sw   x1, 0(x21)          # store base d1 from ALU (-> 0x30)
    lw   x22, 0x30(x31)
    lb   x23, 0(x31)
    addi x24, x23, 0          # byte load-use
    lhu  x25, 4(x31)
    add  x26, x25, x25       # half load-use
    lw   x27, 0(x31)
    sb   x27, 0x34(x31)      # load -> store data (byte)
    lw   x28, 0x34(x31)
    sw   x1, 192(x31)
    sw   x2, 196(x31)
    sw   x3, 200(x31)
    sw   x4, 204(x31)
    sw   x5, 208(x31)
    sw   x6, 212(x31)
    sw   x7, 216(x31)
    sw   x8, 220(x31)
    sw   x9, 224(x31)
    sw   x10, 228(x31)
    sw   x11, 232(x31)
    sw   x12, 236(x31)
    sw   x13, 240(x31)
    sw   x14, 244(x31)
    sw   x15, 248(x31)
    sw   x18, 252(x31)
    sw   x21, 256(x31)
    sw   x22, 260(x31)
    sw   x23, 264(x31)
    sw   x24, 268(x31)
    sw   x25, 272(x31)
    sw   x26, 276(x31)
    sw   x27, 280(x31)
    sw   x28, 284(x31)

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
