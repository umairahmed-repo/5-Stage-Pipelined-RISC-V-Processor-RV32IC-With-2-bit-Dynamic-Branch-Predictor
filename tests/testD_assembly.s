# ============================================================================
# RV32I TEST D: control hazards (flush, wrong-path side effects, branch operand forwarding)
#   - No JALR, no FENCE, no misaligned access. Fits in < 256 words.
#   - Data base x31 = 0 (first instruction). Result k is stored at 0x80 + 4*k.
#   - Ends by writing 0x600D600D to 0x1FC, then spins on jal x0,0.
# ============================================================================
    .text
    .globl _start
_start:
    addi  x31, x0, 0                # DATA base
# ---- setup ----
    addi  x1, x0, 5
    addi  x2, x0, 5
    addi  x5, x0, 0x55
    addi  x7, x0, 7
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
    sw    x5, 0(x31)               # mem[0] = 0x55
    nop
    nop
    nop
# markers: wrong-path writes must NOT commit (expect 0); guard words 0x40.. must stay 0
# T1: ALU -> branch d1, taken
    addi  x4, x0, 5
    beq   x4, x1, d1
    addi  x10, x0, 0x11            # wrong path (reg write)
    sw    x5, 64(x31)          # wrong path (store)
d1:
# T2: ALU -> branch d2, taken
    addi  x4, x0, 6
    nop
    bne   x4, x1, d2
    addi  x11, x0, 0x11            # wrong path (reg write)
    sw    x5, 68(x31)          # wrong path (store)
d2:
# T2b: ALU -> branch d3, taken
    addi  x4, x0, 7
    nop
    nop
    beq   x4, x7, d2b
    addi  x25, x0, 0x11            # wrong path (reg write)
    sw    x5, 72(x31)          # wrong path (store)
d2b:
# T3: two operands forwarded from different stages, taken
    addi  x4, x0, 8
    addi  x6, x0, 8
    beq   x4, x6, d3
    addi  x12, x0, 0x11            # wrong path (reg write)
    sw    x5, 76(x31)          # wrong path (store)
d3:
# T4: load -> branch d1 (stall), taken
    lw    x4, 0(x31)
    beq   x4, x5, d4
    addi  x13, x0, 0x11            # wrong path (reg write)
    sw    x5, 80(x31)          # wrong path (store)
d4:
# T5: load -> branch d1 (stall), NOT taken: fall-through must execute (x14=2)
    lw    x4, 0(x31)
    bne   x4, x5, d5
    addi  x14, x0, 2
d5:
# T6: back-to-back taken branches (2nd is the target of 1st)
    beq   x1, x2, t6a
    addi  x15, x0, 0x11            # wrong path (reg write)
    sw    x5, 84(x31)          # wrong path (store)
t6a:
    beq   x1, x2, t6b
    addi  x15, x0, 0x11            # wrong path (reg write)
    sw    x5, 88(x31)          # wrong path (store)
t6b:
# T7: not-taken branch directly followed by taken branch; target executes (x17=2)
    bne   x1, x2, t7
    beq   x1, x2, t7
    addi  x16, x0, 0x11            # wrong path (reg write)
    sw    x5, 92(x31)          # wrong path (store)
t7:
    addi  x17, x0, 2
# T8: taken branch whose wrong path holds another (would-be-taken) branch
    beq   x1, x2, t8
    beq   x1, x2, bad8
    sw    x5, 96(x31)          # wrong path
bad8:
    addi  x18, x0, 0x33            # wrong path (only if mispredicted)
    sw    x5, 100(x31)          # wrong path
t8:
# T9: JAL, then branch at the target with forwarded operand
    jal   x0, t9
    addi  x19, x0, 0x11            # wrong path (reg write)
    sw    x5, 104(x31)          # wrong path (store)
t9:
    addi  x4, x0, 1
    beq   x4, x4, t9b
    addi  x19, x0, 0x11            # wrong path (reg write)
    sw    x5, 108(x31)          # wrong path (store)
t9b:
# T10: JAL chain with links
    jal   x20, t10a
    addi  x21, x0, 0x11            # wrong path
t10a:
    jal   x22, t10b
    addi  x21, x0, 0x22            # wrong path
t10b:
# T15: taken branch with a load + load-use in the wrong path
    beq   x1, x2, t15
    lw    x23, 0(x31)             # wrong path
    add   x24, x23, x23         # wrong path
t15:
# T11: loop with back-to-back dependent branch: x6 = 5+4+3+2+1 = 15, x4 = 0
    addi  x4, x0, 5
    addi  x6, x0, 0
loop:
    add   x6, x6, x4
    addi  x4, x4, -1
    bne   x4, x0, loop
    sw   x4, 128(x31)
    sw   x6, 132(x31)
    sw   x10, 136(x31)
    sw   x11, 140(x31)
    sw   x12, 144(x31)
    sw   x13, 148(x31)
    sw   x14, 152(x31)
    sw   x15, 156(x31)
    sw   x16, 160(x31)
    sw   x17, 164(x31)
    sw   x18, 168(x31)
    sw   x19, 172(x31)
    sw   x20, 176(x31)
    sw   x21, 180(x31)
    sw   x22, 184(x31)
    sw   x23, 188(x31)
    sw   x24, 192(x31)
    sw   x25, 196(x31)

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
