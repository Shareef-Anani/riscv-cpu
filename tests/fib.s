# Iterative Fibonacci: fib(0..19) written to an array; a0 = fib(19) = 4181.
.data
fibs: .space 80
.text
    li   sp, 0x3ffc
    li   gp, 0x1800
    la   t0, fibs
    li   t1, 0
    li   t2, 1
    sw   t1, 0(t0)
    sw   t2, 4(t0)
    li   t3, 18
loop:
    add  a0, t1, t2
    sw   a0, 8(t0)
    mv   t1, t2
    mv   t2, a0
    addi t0, t0, 4
    addi t3, t3, -1
    bnez t3, loop
done:
    j done