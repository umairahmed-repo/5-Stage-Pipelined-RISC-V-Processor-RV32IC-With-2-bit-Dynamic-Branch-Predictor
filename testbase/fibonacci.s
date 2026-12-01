_start:
    addi x1, x0, 5       # Number of terms
    addi x2, x0, 0       # Previous
    addi x3, x0, 1       # Current
    addi x4, x0, 0       # Counter
    addi x6, x0, 256     # Memory pointer

loop:
    beq  x4, x1, done

    sw   x2, 0(x6)       # Store Fibonacci term

    add  x5, x2, x3      # Next = previous + current
    addi x2, x3, 0       # Previous = current
    addi x3, x5, 0       # Current = next
    addi x4, x4, 1       # Counter++
    addi x6, x6, 4       # Next memory address

    jal x0, loop

done:
end:
    jal x0, end