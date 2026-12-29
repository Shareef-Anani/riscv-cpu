`timescale 1ns/1ps
// Runs one assembled program on the CPU and writes the final register and
// data-memory state to <PROG>.sim.out for scripts/run_tests.py to compare.
module tb_cpu;
  logic clk = 1'b0;
  logic rst = 1'b1;
  always #5 clk = ~clk;

  logic [31:0] leds;
  cpu dut (.clk(clk), .rst(rst), .leds(leds));

  localparam logic [31:0] HALT = 32'h0000006f;
  localparam int MAX_CYCLES = 1_000_000;
  string prog;
  int fd, cycles;
  bit trace;

  // +TRACE prints one line per instruction: handy next to the RARS GUI when a test fails
  always @(negedge clk)
    if (trace && !rst)
      $display("pc=%h instr=%h  rd=x%0d <- %h%s", dut.pc, dut.instr, dut.instr[11:7],
               dut.wb_val, dut.reg_we ? "" : "  (no write)");

  initial begin
    if (!$value$plusargs("PROG=%s", prog))
      $fatal(1, "Usage: vvp tb_cpu.vvp +PROG=build/tests/<name>");
    $readmemh({prog, ".text.hex"}, dut.u_imem.mem);
    $readmemh({prog, ".data.hex"}, dut.u_dmem.mem);
    trace = $test$plusargs("TRACE");
    if ($test$plusargs("WAVES")) begin
      $dumpfile({prog, ".vcd"});
      $dumpvars(0, tb_cpu);
    end

    repeat (2) @(posedge clk);
    rst = 1'b0;

    cycles = 0;
    @(negedge clk); // check mid-cycle, when signals are settled
    while (dut.instr != HALT && cycles < MAX_CYCLES) begin
      @(negedge clk);
      cycles++;
    end
    if (cycles == MAX_CYCLES) $fatal(1, "TIMEOUT: program never reached its halt loop");

    fd = $fopen({prog, ".sim.out"}, "w");
    for (int i = 1; i < 32; i++)
      $fdisplay(fd, "x%0d 0x%08h", i, dut.u_rf.regs[i]);
    for (int i = 0; i < $size(dut.u_dmem.mem); i++)
      $fdisplay(fd, "m%0d 0x%08h", i, dut.u_dmem.mem[i]);
    $fclose(fd);
    $display("HALT reached after %0d cycles", cycles);
    $finish;
  end
endmodule