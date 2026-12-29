# RV32I RISC-V CPU in SystemVerilog

A single-cycle processor that runs the 37 RV32I base instructions, everything except FENCE, ECALL and EBREAK. Every test program runs on both this CPU and the [RARS](https://github.com/TheThirdOne/rars) simulator, and the final registers and data memory must match. The design is synthesized for an Intel Cyclone IV E FPGA on a Terasic DE2-115 board.

## Results

| Metric | Value |
| --- | --- |
| Instructions | 37 (RV32I minus FENCE, ECALL and EBREAK) |
| Test programs | 7, all matching RARS |
| Unit test checks | 112,441 across the ALU, immediate generator and register file |
| FPGA | Cyclone IV E EP4CE115F29C7 (DE2-115) |
| Logic elements | 1,185 of 114,480 (1%) |
| Memory bits | 67,584 of 3,981,312 (2%) |
| Fmax | 35.43 MHz |

The full synthesis report, with resources by module and notes on each number, is in [docs/results.md](docs/results.md).

## Design

Each instruction finishes in one clock cycle. The PC fetches an instruction, the decoder sets the control signals, the register file and immediate generator supply the operands, the ALU computes a result or an address, data memory handles loads and stores, and the result is written back to the register file.

| File | What it does |
| --- | --- |
| `rtl/cpu_pkg.sv` | Opcodes and control-signal types shared by every module |
| `rtl/alu.sv` | Add, subtract, shifts, signed and unsigned comparisons, logic operations |
| `rtl/regfile.sv` | 32 × 32-bit registers with two read ports and one write port; x0 always reads 0 |
| `rtl/imm_gen.sv` | Builds and sign-extends the I, S, B, U and J immediates |
| `rtl/decoder.sv` | Turns the opcode, funct3 and bit 30 into control signals |
| `rtl/imem.sv` | 8 KB instruction memory |
| `rtl/dmem.sv` | 8 KB data memory with byte enables for byte and halfword stores |
| `rtl/cpu.sv` | Top level: PC and branch logic, operand and writeback muxes, load/store byte lanes, LED register |

### Memory map

| Address | Contents |
| --- | --- |
| `0x0000`–`0x1FFF` | Instruction memory (2,048 words) |
| `0x2000`–`0x3FFF` | Data memory (2,048 words); the stack starts at `0x3FFC` |
| `0x7F00` | LED register (a store here sets the LEDs) |

This matches the RARS "compact, text at address 0" memory configuration, so programs assemble for both without changes.

### Memories built for FPGA block RAM

The Cyclone IV's M9K block RAM only reads on a clock edge. To keep the CPU single-cycle anyway:

- **Instruction memory** is read with the *next* PC on each rising edge, so the instruction for the new PC is ready as soon as the cycle starts.
- **Data memory** is clocked on the falling edge, which gives loads and stores the second half of the cycle.

## Verification

- **Program regression (`make test`).** For each program in `tests/`, RARS assembles it and runs it as the reference model. Icarus Verilog then runs the same machine code on the CPU, and `scripts/run_tests.py` compares registers x1–x31 and all 2,048 data-memory words. Any mismatch is printed with the register's ABI name or the memory address.
- **Module testbenches (`make unit`).** These are self-checking: the ALU gets 110,396 checks, the immediate generator 11 instructions assembled by RARS, and the register file 2,034 checks, including that x0 stays 0.
- **Assertions.** During simulation, `cpu.sv` flags a misaligned PC or an illegal instruction.
- **Lint (`make lint`).** Verilator lint runs clean.

| Program | What it tests |
| --- | --- |
| `first.s` | Bring-up: only LUI, ADDI and JAL |
| `alu_ops.s` | Every R-type and I-type ALU instruction, with sign and shift edge cases |
| `branches.s` | Each branch type, taken once and not taken once |
| `load_store.s` | Byte, halfword and word loads and stores at every alignment, signed and unsigned |
| `fib.s` | Fibonacci numbers 0 to 19 written to an array in data memory |
| `sort.s` | Bubble sort of 10 signed words, called as a function (JAL, JALR and the stack) |
| `leds.s` | A store to the LED register at `0x7F00` |

![GTKWave trace of fib.s](docs/waveform.png)

*The start of `fib.s` in GTKWave: the PC steps by 4 through setup, then the loop's branch at `0x44` jumps back to `0x2C`.*

## FPGA build

`quartus/fpga_top.sv` wraps the CPU for the DE2-115. The 50 MHz board clock drives the CPU, KEY0 is reset, and the low 18 bits of the LED register drive the red LEDs. The demo program `quartus/blink.s` counts up in binary on those LEDs.

Fmax is 35.43 MHz, below the board's 50 MHz clock: in a single-cycle design, one clock period has to cover fetch, decode, register read, the ALU, the memory access and writeback. To run on the board, the CPU needs a slower clock, such as 25 MHz from one of the FPGA's PLLs.

## Run it

On Ubuntu or Lubuntu 24.04:

```bash
sudo apt install iverilog verilator gtkwave default-jre make python3
git clone https://github.com/Shareef-Anani/riscv-cpu.git
cd riscv-cpu
curl -L -o tools/rars.jar https://github.com/TheThirdOne/rars/releases/download/v1.6/rars1_6.jar

make unit             # module testbenches
make test             # every program in tests/, compared against RARS
make lint             # Verilator lint
make waves TEST=fib   # run one program and open its waveform in GTKWave
```

To add a test, write `tests/<name>.s`. Start it with `li sp, 0x3ffc` and `li gp, 0x1800`, end it with `done: j done` (the testbench stops there), use named labels only, and stick to RV32I instructions. `make test` picks it up automatically.

To rebuild the FPGA design:

1. Assemble the demo program:

   ```bash
   java -jar tools/rars.jar nc mc CompactTextAtZero a dump .text HexText quartus/blink.hex quartus/blink.s
   ```

2. Open `quartus/riscv-cpu.qpf` in Quartus Prime Lite and run **Processing → Start Compilation**.

## Repository layout

```
rtl/       CPU source
tb/        module and CPU testbenches
tests/     RISC-V assembly test programs
scripts/   run_tests.py, the regression against RARS
quartus/   DE2-115 wrapper, blink demo and Quartus project
docs/      synthesis results and waveform screenshot
tools/     rars.jar goes here (downloaded, not committed)
```

## Next steps

- **5-stage pipeline** with forwarding, load-use stalls and branch flushing, so each clock period covers only one stage, which raises Fmax.
- **A PLL clock** in `fpga_top` so the CPU meets timing, then run `blink.s` on a DE2-115.
- **The M extension** (multiply and divide), which RARS already supports for testing.

---

Shareef Anani, Electrical and Computer Engineering, The Ohio State University · [LinkedIn](https://www.linkedin.com/in/shareef-anani1)
