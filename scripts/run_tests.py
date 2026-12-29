#!/usr/bin/env python3
"""Regression: run every tests/*.s on RARS (the reference) and on your CPU, then compare.

Usage:  python3 scripts/run_tests.py            # all tests
        python3 scripts/run_tests.py fib sort   # only tests/fib.s and tests/sort.s
"""
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
BUILD = ROOT / "build" / "tests"
RARS = ["java", "-jar", str(ROOT / "tools" / "rars.jar"), "nc", "mc", "CompactTextAtZero", "ae1", "se1"]
IMEM_WORDS = 2048        # must match the IMEM_WORDS parameter in rtl/cpu.sv
DMEM_WORDS = 2048        # must match DMEM_WORDS: data memory covers 0x2000-0x3FFC
DATA_BASE = 0x2000
MAX_STEPS = "1000000"
ABI = ["zero", "ra", "sp", "gp", "tp", "t0", "t1", "t2", "s0", "s1", "a0", "a1", "a2", "a3", "a4", "a5",
       "a6", "a7", "s2", "s3", "s4", "s5", "s6", "s7", "s8", "s9", "s10", "s11", "t3", "t4", "t5", "t6"]


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"Command failed: {' '.join(cmd)}\n{r.stdout}{r.stderr}")
    return r.stdout + r.stderr


def pad_hex(path, words):
    """Pad a RARS hex dump with zeros so $readmemh fills the whole memory (no warnings)."""
    lines = path.read_text().split() if path.exists() else []   # no .data section -> no file
    path.write_text("\n".join(lines + ["00000000"] * (words - len(lines))) + "\n")


def compile_cpu():
    rtl = sorted((ROOT / "rtl").glob("*.sv"), key=lambda p: p.name != "cpu_pkg.sv")  # package first
    out = BUILD.parent / "tb_cpu.vvp"
    run(["iverilog", "-g2012", "-o", str(out), *map(str, rtl), str(ROOT / "tb" / "tb_cpu.sv")])
    return out


def reference_state(asm, base):
    """Assemble with RARS, then run it in RARS and read back x1-x31 and data memory."""
    run(RARS + ["a", "dump", ".text", "HexText", f"{base}.text.hex",
                "dump", ".data", "HexText", f"{base}.data.hex", str(asm)])
    pad_hex(pathlib.Path(f"{base}.text.hex"), IMEM_WORDS)
    pad_hex(pathlib.Path(f"{base}.data.hex"), DMEM_WORDS)
    last = DATA_BASE + 4 * (DMEM_WORDS - 1)
    out = run(RARS + [MAX_STEPS, *[f"x{i}" for i in range(1, 32)], f"0x{DATA_BASE:x}-0x{last:x}", str(asm)])
    state, mem = {}, []
    for line in out.splitlines():
        if m := re.match(r"(x\d+)\s+0x([0-9a-f]{8})", line):
            state[m[1]] = int(m[2], 16)
        elif line.startswith("Mem["):
            mem += [int(w, 16) for w in line.split()[1:]]
    for i, word in enumerate(mem):
        state[f"m{i}"] = word
    return state


def sim_state(vvp, base):
    """Run the program on the CPU; return its final state and any error lines."""
    result = pathlib.Path(f"{base}.sim.out")
    result.unlink(missing_ok=True)                  # never compare against a stale result
    r = subprocess.run(["vvp", "-n", str(vvp), f"+PROG={base}"], capture_output=True, text=True)
    lines = (r.stdout + r.stderr).splitlines()
    errors = [l for l in lines if "ERROR" in l or "FATAL" in l or "TIMEOUT" in l]
    if r.returncode != 0 and not errors:
        errors = lines[-3:]
    state = {}
    if result.exists():
        for line in result.read_text().splitlines():
            name, value = line.split()
            state[name] = int(value, 16)
    return state, errors


def main():
    BUILD.mkdir(parents=True, exist_ok=True)
    names = sys.argv[1:] or sorted(p.stem for p in (ROOT / "tests").glob("*.s"))
    vvp = compile_cpu()
    failed = 0
    for name in names:
        base = BUILD / name
        expected = reference_state(ROOT / "tests" / f"{name}.s", base)
        actual, errors = sim_state(vvp, base)
        diffs = [k for k in expected if actual.get(k) != expected[k]] if actual else []
        if diffs or errors:
            failed += 1
            print(f"FAIL  {name}")
            for e in errors[:5]:
                print(f"      {e}")
            for k in diffs[:10]:
                where = (f"mem[0x{DATA_BASE + 4 * int(k[1:]):04x}]" if k.startswith("m")
                         else f"{k} ({ABI[int(k[1:])]})")
                print(f"      {where}: expected 0x{expected[k]:08x}, got 0x{actual.get(k, 0):08x}")
        else:
            print(f"PASS  {name}")
    print(f"\n{len(names) - failed}/{len(names)} tests passed")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()