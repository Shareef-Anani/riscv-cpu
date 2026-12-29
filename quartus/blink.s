# Counts up in binary on the red LEDs, about 12 times a second at 50 MHz.
.text
    li   t0, 0x7f00
    li   t1, 0     
loop:
    sw   t1, 0(t0)
    addi t1, t1, 1
    li   t2, 2000000
delay:
    addi t2, t2, -1
    bnez t2, delay
    j    loop