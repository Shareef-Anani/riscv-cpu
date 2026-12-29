# FPGA synthesis results

The single-cycle RV32I CPU uses 1,185 logic elements (1% of the Cyclone IV E on the DE2-115) and has an Fmax of 35.43 MHz, below the board's 50 MHz clock.

| Build detail | Value |
| --- | --- |
| Tool | Quartus Prime Lite 25.1std.0, Build 1129 |
| Device | Cyclone IV E EP4CE115F29C7 (Terasic DE2-115) |
| Top level | `quartus/fpga_top.sv`, running the LED demo `quartus/blink.s` |
| Timing constraint | 50 MHz (20 ns period) on `CLOCK_50`, in `quartus/fpga_top.sdc` |
| Compiled | 2026-12-29 |

## Summary

| Resource | Used | Available | Share |
| --- | ---: | ---: | ---: |
| Logic elements | 1,185 | 114,480 | 1% |
| Registers | 223 | | |
| Memory bits | 67,584 | 3,981,312 | 2% |
| Pins | 23 | 529 | 4% |
| 9-bit multipliers | 0 | 532 | 0% |
| PLLs | 0 | 4 | 0% |
| **Fmax (`clk50`)** | **35.43 MHz** | | |

## Resources by module

From Quartus's *Resource Utilization by Entity* report. Logic cells count combinational logic and registers together.

| Module | Logic cells | Registers | Memory bits | What it contains |
| --- | ---: | ---: | ---: | --- |
| `alu` | 493 | 0 | 0 | Add/subtract, comparisons, shifters, logic ops |
| `cpu` (own logic) | 393 | 50 | 0 | PC, next-PC and branch logic, operand and writeback muxes, load/store byte lanes, LED register |
| `regfile` | 113 | 150 | 2,048 | 32 × 32-bit registers, two read ports |
| `imem` | 44 | 23 | 0 | Instruction memory (see notes) |
| `imm_gen` | 35 | 0 | 0 | Immediate extraction and sign extension |
| `decoder` | 20 | 0 | 0 | Control signals from opcode, funct3 and bit 30 |
| `dmem` | 6 | 0 | 65,536 | 2,048 × 32-bit data memory in block RAM |
| **Total** | **1,104** | **223** | **67,584** | |

The Flow Summary's 1,185 logic elements is the device-level total after placement.

## Notes

- **The ALU is the largest block,** at 45% of the CPU's logic cells. Most of that is the 32-bit shifters, plus the adder, subtractor and comparators.
- **Data memory maps to block RAM as intended:** 65,536 bits is exactly 2,048 words × 32 bits, with only 6 logic cells around it.
- **The register file also went into block RAM.** Quartus built two 32 × 32-bit copies, 1,024 bits each, one per read port. That works because the read addresses come straight from the instruction memory's output register.
- **The instruction memory became logic, not block RAM:** 0 memory bits, 44 logic cells and 23 registers. `blink.hex` holds only 10 instructions, so Quartus built that small ROM from logic instead of an M9K block. A full-size program would put it in block RAM, adding up to 65,536 memory bits. Every one of the 32 instruction bits still varies across the program, so the logic counts for the rest of the CPU apply to a general CPU, not only to this program.
- **Fmax is below the board clock.** 35.43 MHz means the slowest path takes 28.2 ns, and a 50 MHz clock allows 20 ns. In this single-cycle design, one clock period has to cover fetch, decode, register read, ALU, memory access and writeback. The data memory, clocked on the falling edge, gets only half of that period.
- **To run on the DE2-115,** the CPU needs a clock below 35.43 MHz, for example 25 MHz from one of the four PLLs.

## How to reproduce

1. In the Linux VM, run `make test` (all 7 programs must pass), then assemble the demo program:

   ```bash
   java -jar tools/rars.jar nc mc CompactTextAtZero a dump .text HexText quartus/blink.hex quartus/blink.s
   ```

2. On Windows, open the Quartus project in `quartus/` and run **Processing → Start Compilation**.
3. Read the **Flow Summary**, **Analysis & Synthesis → Resource Utilization by Entity**, and **Timing Analyzer → Fmax Summary** reports.

## Next steps

- **Pipeline the CPU** (fetch, decode, execute, memory, writeback). A shorter path per stage raises Fmax, and it removes the half-cycle limit on data memory.
- **Share one adder** for ADD, SUB, SLT and SLTU to cut the ALU's logic, then compare the ALU's logic cell count against the 493 here.
- **Add a 25 MHz PLL** in `fpga_top` so the CPU runs within timing on the board.
