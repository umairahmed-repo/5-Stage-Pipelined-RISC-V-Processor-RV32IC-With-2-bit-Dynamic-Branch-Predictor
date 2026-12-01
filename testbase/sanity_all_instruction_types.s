_start:

    # ------------------------------------------------
    # 1. Arithmetic instructions
    # ------------------------------------------------
    addi x1, x0, 10
    addi x2, x0, 20
    add  x3, x1, x2       # 30
    sub  x4, x2, x1       # 10
    add  x5, x3, x4       # 40
    addi x6, x5, -10      # 30

    # ------------------------------------------------
    # 2. Logical instructions
    # ------------------------------------------------
    and  x7, x1, x2
    or   x8, x1, x2
    xor  x9, x1, x2
    andi x10, x2, 15
    ori  x11, x1, 16
    xori x12, x1, 3

    # ------------------------------------------------
    # 3. Shift instructions
    # ------------------------------------------------
    addi x13, x0, 4
    slli x14, x13, 2      # 16
    srli x15, x14, 1      # 8
    srai x16, x14, 1      # 8
    sll  x17, x1, x13     # 160
    srl  x18, x17, x13    # 10
    sra  x19, x17, x13    # 10

    # ------------------------------------------------
    # 4. Comparison instructions
    # ------------------------------------------------
    slt  x20, x1, x2      # 1
    slt  x21, x2, x1      # 0
    sltu x22, x1, x2      # 1
    slti x23, x1, 15      # 1
    sltiu x24, x1, -1     # 1

    # ------------------------------------------------
    # 5. Upper immediate instructions
    # ------------------------------------------------
    lui   x25, 0x12345
    auipc x26, 0

    # ------------------------------------------------
    # 6. Memory instructions
    # ------------------------------------------------
    # x27 is the data memory base address.
    addi x27, x0, 256

    # Construct 0x12345678
    lui  x28, 0x12345
    addi x28, x28, 0x678

    sw x28, 0(x27)
    lw x29, 0(x27)

    # Byte access
    addi x28, x0, -128
    sb x28, 4(x27)
    lb  x1, 4(x27)        # -128 (sign extended)
    lbu x2, 4(x27)        # 128 (zero extended)

    # Halfword access
   lui x28, 0xFFFF8       # x28 = 0xFFFF8000
    sh x28, 6(x27)
    lh  x3, 6(x27)        # -32768
    lhu x4, 6(x27)        # 32768

    # ------------------------------------------------
    # 7. Load-use dependency
    # ------------------------------------------------
    lw   x5, 0(x27)
    addi x6, x5, 1        # Uses immediately loaded value
    add  x7, x6, x5      # Back-to-back dependency

    # ------------------------------------------------
    # 8. Forwarding dependencies
    # ------------------------------------------------
    addi x8, x0, 5
    addi x9, x8, 5
    addi x10, x9, 5
    sub  x11, x10, x8

    # ------------------------------------------------
    # 9. Branch instructions
    # ------------------------------------------------
    addi x12, x0, 10
    addi x13, x0, 20
    addi x30, x0, 0      # Error counter

    # BEQ: taken
    beq x12, x12, beq_ok
    addi x30, x30, 1
beq_ok:

    # BEQ: not taken
    beq x12, x13, beq_fail
    jal x0, beq_next
beq_fail:
    addi x30, x30, 1
beq_next:

    # BNE: taken
    bne x12, x13, bne_ok
    addi x30, x30, 1
bne_ok:

    # BNE: not taken
    bne x12, x12, bne_fail
    jal x0, bne_next
bne_fail:
    addi x30, x30, 1
bne_next:

    # BLT: taken
    blt x12, x13, blt_ok
    addi x30, x30, 1
blt_ok:

    # BGE: taken
    bge x13, x12, bge_ok
    addi x30, x30, 1
bge_ok:

    # BLTU: taken
    bltu x12, x13, bltu_ok
    addi x30, x30, 1
bltu_ok:

    # BGEU: taken
    bgeu x13, x12, bgeu_ok
    addi x30, x30, 1
bgeu_ok:

    # ------------------------------------------------
    # 10. JAL instruction
    # ------------------------------------------------
    jal x14, jal_target
    addi x30, x30, 1    # Must be skipped
jal_target:
    # x14 contains the return address

    # ------------------------------------------------
    # 11. JALR instruction
    # ------------------------------------------------
    la x15, jalr_target
    jalr x16, 0(x15)
    addi x30, x30, 1    # Must be skipped

jalr_target:
    # x16 contains the return address

    # ------------------------------------------------
    # 12. Store final test results
    # ------------------------------------------------
    # Error counter: should be zero
    sw x30, 32(x27)

    # Store selected results for inspection
    sw x3,  36(x27)
    sw x5,  40(x27)
    sw x6,  44(x27)
    sw x7,  48(x27)
    sw x29, 52(x27)

    # ------------------------------------------------
    # 13. End simulation by looping forever
    # ------------------------------------------------
end:
    jal x0, end