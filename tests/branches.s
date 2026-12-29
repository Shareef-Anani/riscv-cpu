# Each branch is taken once and not taken once; a0 counts correct outcomes (expect 6).
.text
    li   sp, 0x3ffc
    li   gp, 0x1800
    li   a0, 0
    li   t0, -1
    li   t1, 1
    beq  t0, t0, ok_beq
    j    fail
ok_beq:
    addi a0, a0, 1
    beq  t0, t1, fail
    bne  t0, t1, ok_bne
    j    fail
ok_bne:
    addi a0, a0, 1
    bne  t0, t0, fail

    # -1 < 1 signed
    blt  t0, t1, ok_blt
    j    fail
ok_blt:
    addi a0, a0, 1
    blt  t1, t0, fail
    bge  t1, t0, ok_bge
    j    fail
ok_bge:
    addi a0, a0, 1
    bge  t0, t1, fail

    # 1 < 0xFFFFFFFF unsigned
    bltu t1, t0, ok_bltu
    j    fail
ok_bltu:
    addi a0, a0, 1
    bltu t0, t1, fail
    bgeu t0, t1, ok_bgeu
    j    fail
ok_bgeu:
    addi a0, a0, 1
    bgeu t1, t0, fail
    li   a1, 0
    li   t2, 5

# backward branch: loop 5 times
count_loop:
    addi a1, a1, 1
    addi t2, t2, -1
    bnez t2, count_loop
    j    done
fail:
    li   a0, -1
done:
    j done