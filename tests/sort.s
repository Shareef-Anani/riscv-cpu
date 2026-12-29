# Bubble sort of 10 signed words, called as a function (exercises jal/jalr and the stack).
.data
arr: .word 42, -7, 19, 0, 88, -100, 3, 3, 1024, -1
.text
    li   sp, 0x3ffc
    li   gp, 0x1800
    la   a0, arr
    li   a1, 10
    jal  ra, bubble_sort
    j    done

# a0 = array base, a1 = length
bubble_sort:
    addi sp, sp, -8
    sw   s0, 4(sp)
    sw   s1, 0(sp)
    addi s0, a1, -1
outer:
    blez s0, finished
    mv   t0, a0
    mv   s1, s0
inner:
    lw   t1, 0(t0)
    lw   t2, 4(t0)
    ble  t1, t2, no_swap
    sw   t2, 0(t0)
    sw   t1, 4(t0)
no_swap:
    addi t0, t0, 4
    addi s1, s1, -1
    bnez s1, inner
    addi s0, s0, -1
    j    outer
finished:
    lw   s1, 0(sp)
    lw   s0, 4(sp)
    addi sp, sp, 8
    ret
done:
    j done