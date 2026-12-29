# Every R-type and I-type ALU instruction, including sign/shift edge cases.
.text
    li   sp, 0x3ffc
    li   gp, 0x1800
    li   t0, -7              # 0xFFFFFFF9
    li   t1, 3
    # ignore writes to x0
    add  zero, t1, t1
    add  s0, t0, t1          # -4
    sub  s1, t0, t1          # -10
    and  s2, t0, t1
    or   s3, t0, t1
    xor  s4, t0, t1
    sll  s5, t1, t1          # 3 << 3 = 24
    srl  s6, t0, t1          # logical: zeros shifted in
    sra  s7, t0, t1          # arithmetic: sign bit shifted in
    slt  s8, t0, t1          # -7 < 3 signed   -> 1
    sltu s9, t0, t1          # big < 3 unsigned -> 0
    addi a0, t0, -2048       # most negative 12-bit immediate
    andi a1, t0, 0x7ff
    ori  a2, zero, -1
    xori a3, t0, -1          # bitwise NOT
    slli a4, t1, 31
    srli a5, t0, 28
    srai a6, t0, 28
    slti a7, t0, -6
    sltiu t2, t1, -1         # immediate sign-extends to 0xFFFFFFFF
    lui  t3, 0xABCDE
    auipc t4, 1
done:
    j done