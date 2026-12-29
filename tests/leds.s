# Writes a value to the LED register at 0x7F00 (memory-mapped I/O).
.text
    li   sp, 0x3ffc
    li   gp, 0x1800
    li   t0, 0x7f00
    li   t1, 0x2A
    sw   t1, 0(t0)
    mv   a0, t1
done:
    j done