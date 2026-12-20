# Usage:  make test | make unit | make lint | make waves TEST=fib | make clean
.RECIPEPREFIX := >
RTL      := rtl/cpu_pkg.sv $(filter-out rtl/cpu_pkg.sv,$(wildcard rtl/*.sv))
UNIT_TBS := $(filter-out tb/tb_cpu.sv,$(wildcard tb/tb_*.sv))
NOISE    := -e "sorry: constant selects" -e "unique/unique0"

.PHONY: test unit lint waves clean

test:   # run every tests/*.s on RARS and on the CPU, then compare
> python3 scripts/run_tests.py

unit:   # run each module testbench: tb/tb_<module>.sv
> @mkdir -p build && rm -f build/*.result
> @for tb in $(UNIT_TBS); do \
>   name=$$(basename $$tb .sv); \
>   rm -f build/$$name.vvp; \
>   iverilog -g2012 -s $$name -o build/$$name.vvp $(RTL) $$tb 2>&1 | grep -v $(NOISE); \
>   vvp -n build/$$name.vvp 2>&1 | grep -E "PASS|FAIL" > build/$$name.result \
>     || echo "FAIL: $$name did not run" > build/$$name.result; \
>   cat build/$$name.result; \
> done
> @! grep -q FAIL build/*.result

lint:   # static checks: widths, latches, incomplete cases
> verilator --lint-only -Wall -Wno-UNUSEDSIGNAL --top-module cpu $(RTL)

waves:  # make waves TEST=fib  -> run one program and open its waveform
> python3 scripts/run_tests.py $(TEST)
> vvp -n build/tb_cpu.vvp +PROG=build/tests/$(TEST) +WAVES > /dev/null
> gtkwave build/tests/$(TEST).vcd &

clean:
> rm -rf build