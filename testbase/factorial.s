_start:
    addi x1, x0, 5       # Input n = 5
    addi x2, x0, 1       # Factorial result = 1
    addi x3, x0, 2       # Current factorial multiplier = 2

factorial_loop:
    blt  x1, x3, done   # If n < multiplier, finish

    addi x4, x0, 0       # Temporary multiplication result
    addi x5, x0, 0       # Addition counter

multiply_loop:
    beq  x5, x3, multiply_done
    add  x4, x4, x2      # Repeated addition
    addi x5, x5, 1
    jal  x0, multiply_loop

multiply_done:
    addi x2, x4, 0       # Update factorial result
    addi x3, x3, 1       # Next multiplier
    jal  x0, factorial_loop

done:
    addi x6, x0, 256
    sw   x2, 0(x6)       # Store factorial at address 256

end:
    jal x0, end
