# ============================================================================
# RV32I TEST F: branch-predictor test (loops and branch patterns)
#   Correctness: results must be right no matter what the predictor does.
#   Performance: cycle count to reach the final spin loop shows the predictor
#   working (see expected_F.txt for mispredict counts and a cycle model).
#   No JALR/FENCE, no loads. Data base x31 = 0. Results at 0x80+4k, marker 0x1FC.
# ============================================================================
    .text
    .globl _start
_start:
    addi  x31, x0, 0                # DATA base
# ---- S1: simple counting loop, back-edge taken 9x, falls through once ----
    addi  x1, x0, 10
    addi  x10, x0, 0
s1: add   x10, x10, x1              # x10 = 10+9+...+1 = 55
    addi  x1, x1, -1
    bne   x1, x0, s1
# ---- S2: nested loops 8 outer x 6 inner (classic 2-bit vs 1-bit test) ----
    addi  x2, x0, 8
    addi  x11, x0, 0
    addi  x12, x0, 0
s2o: addi x3, x0, 6
s2i: addi x11, x11, 1               # inner iterations total = 48
    addi  x3, x3, -1
    bne   x3, x0, s2i               # taken 5x, not taken 1x per outer pass
    addi  x12, x12, 1               # outer iterations = 8
    addi  x2, x2, -1
    bne   x2, x0, s2o
# ---- S3: forward branch ALWAYS taken, 12 iterations ----
    addi  x1, x0, 12
    addi  x13, x0, 0
    addi  x14, x0, 0
s3: beq   x0, x0, s3t               # always taken
    addi  x13, x13, 1               # wrong path: x13 must stay 0
s3t: addi x14, x14, 1               # x14 = 12
    addi  x1, x1, -1
    bne   x1, x0, s3
# ---- S4: forward branch NEVER taken, 12 iterations ----
    addi  x1, x0, 12
    addi  x15, x0, 0
s4: bne   x0, x0, s4t               # never taken
    addi  x15, x15, 1               # fall-through every time: x15 = 12
s4t: addi x1, x1, -1
    bne   x1, x0, s4
# ---- S5: ALTERNATING branch (taken on even x1), 16 iterations ----
    addi  x1, x0, 16
    addi  x16, x0, 0
    addi  x17, x0, 0
s5: andi  x4, x1, 1
    beq   x4, x0, s5e               # taken when x1 even, not taken when odd
    addi  x17, x17, 1               # odd iterations only: x17 = 8
s5e: addi x16, x16, 1               # all iterations: x16 = 16
    addi  x1, x1, -1
    bne   x1, x0, s5
# ---- S6: two nearby branches in one loop with OPPOSITE behaviour ----
    addi  x1, x0, 12
    addi  x18, x0, 0
    addi  x19, x0, 0
s6: beq   x0, x0, s6a               # A: always taken
    addi  x18, x18, 1               # wrong path: x18 must stay 0
s6a: bne  x0, x0, s6b               # B: never taken (must not share A's state)
    addi  x19, x19, 1               # x19 = 12
s6b: addi x1, x1, -1
    bne   x1, x0, s6
    nop
    nop
    nop
    sw   x10, 128(x31)
    sw   x11, 132(x31)
    sw   x12, 136(x31)
    sw   x13, 140(x31)
    sw   x14, 144(x31)
    sw   x15, 148(x31)
    sw   x16, 152(x31)
    sw   x17, 156(x31)
    sw   x18, 160(x31)
    sw   x19, 164(x31)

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
