# Bring-up test: needs only LUI, ADDI and JAL.
.text
    li   sp, 0x3ffc
    li   gp, 0x1800
    li   a0, 42
    addi a1, a0, -50
done:
    j done