# Byte, halfword and word loads/stores at every alignment, signed and unsigned.
.data
src:  .word 0x8091A2B3, 0x7F00FF80
dst:  .space 16
.text
    li   sp, 0x3ffc
    li   gp, 0x1800
    la   t0, src
    la   t1, dst
    lb   s0, 0(t0)
    lb   s1, 3(t0)
    lbu  s2, 3(t0)
    lh   s3, 2(t0)
    lhu  s4, 2(t0)
    lh   s5, 4(t0)
    lw   s6, 4(t0)
    sb   s0, 0(t1)
    sb   s1, 1(t1)
    sb   s2, 2(t1)
    sb   s3, 3(t1)
    sh   s4, 4(t1)
    sh   s5, 6(t1)
    sw   s6, 8(t1)
    lw   a0, 0(t1)           # read back what the byte stores built
    lw   a1, 4(t1)
done:
    j done