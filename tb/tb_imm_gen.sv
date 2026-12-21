`timescale 1ns/1ps
// Checks each immediate format against instruction words assembled by RARS.
module tb_imm_gen;
  import cpu_pkg::*;

  logic [31:0] instr, imm;
  imm_sel_e    select;
  int          errors = 0;

  imm_gen dut (.instr(instr), .sel(select), .imm(imm));

  task automatic check(input string asm, input logic [31:0] word, input imm_sel_e s, input logic [31:0] expected);
    instr = word; select = s;
    #1;
    if (imm !== expected) begin
      errors++;
      $display("FAIL %-22s (%h) %s: got %h, expected %h", asm, word, s.name(), imm, expected);
    end
  endtask

  initial begin
    check("addi x1, x0, -1",     32'hfff00093, IMM_I, 32'hFFFF_FFFF);
    check("addi x2, x3, 2047",   32'h7ff18113, IMM_I, 32'h0000_07FF);
    check("sw x2, -4(x3)",       32'hfe21ae23, IMM_S, 32'hFFFF_FFFC);
    check("sh x5, 100(x6)",      32'h06531223, IMM_S, 32'h0000_0064);
    check("beq x0, x0, -16",     32'hfe0008e3, IMM_B, 32'hFFFF_FFF0);
    check("bne x1, x2, +20",     32'h00209a63, IMM_B, 32'h0000_0014);
    check("lui x5, 0xABCDE",     32'habcde2b7, IMM_U, 32'hABCD_E000);
    check("auipc x6, 0xFFFFF",   32'hfffff317, IMM_U, 32'hFFFF_F000);
    check("jal x1, +8",          32'h008000ef, IMM_J, 32'h0000_0008);
    check("jal x0, -36",         32'hfddff06f, IMM_J, 32'hFFFF_FFDC);
    check("jalr x0, -12(x1)",    32'hff408067, IMM_I, 32'hFFFF_FFF4);
    if (errors == 0) $display("PASS: tb_imm_gen (11 checks)");
    else             $display("FAIL: tb_imm_gen (%0d errors)", errors);
    $finish;
  end
endmodule