`timescale 1ns/1ps
// Self-checking register file test: directed cases + 2,000 random cycles against a model.
module tb_regfile;
  logic        clk = 1'b0;
  logic        we;
  logic [4:0]  rs1, rs2, rd;
  logic [31:0] wd, rd1, rd2;
  logic [31:0] model [0:31];                    // what each register should hold
  int          errors = 0, checks = 0;

  always #5 clk = ~clk;

  regfile dut (.clk(clk), .we(we), .rs1(rs1), .rs2(rs2), .rd(rd), .wd(wd), .rd1(rd1), .rd2(rd2));

  // Drive one write, let the rising edge happen, and update the model the same way.
  task automatic write(input logic [4:0] r, input logic [31:0] v, input logic en);
    @(negedge clk);
    we = en; rd = r; wd = v;
    @(posedge clk);
    if (en && r != 5'd0) model[r] = v;
    #1 we = 1'b0;
  endtask

  // Read two registers at once and compare both ports against the model.
  task automatic check(input logic [4:0] a, input logic [4:0] b);
    rs1 = a; rs2 = b;
    #1;                                         // reads are combinational
    checks++;
    if (rd1 !== model[a] || rd2 !== model[b]) begin
      errors++;
      if (errors <= 10)
        $display("FAIL rs1=x%0d -> %h (expected %h), rs2=x%0d -> %h (expected %h)",
                 a, rd1, model[a], b, rd2, model[b]);
    end
  endtask

  initial begin
    we = 1'b0; rd = '0; wd = '0; rs1 = '0; rs2 = '0;
    for (int i = 0; i < 32; i++) model[i] = '0;

    // 1. A different value in each of x1-x31, read back on both ports
    for (int i = 1; i < 32; i++) write(i[4:0], 32'hA000_0000 + i, 1'b1);
    for (int i = 0; i < 32; i++) check(i[4:0], 5'd31 - i[4:0]);

    // 2. A write to x0 must change nothing. Peek inside too: the read port
    //    forces x0 to 0, so it would hide a register file that wrongly stores it.
    write(5'd0, 32'hDEAD_BEEF, 1'b1);
    check(5'd0, 5'd0);
    if (dut.regs[0] !== 32'd0) begin
      errors++;
      $display("FAIL x0 holds %h after a write to x0", dut.regs[0]);
    end

    // 3. With we = 0, a write must change nothing
    write(5'd5, 32'h1234_5678, 1'b0);
    check(5'd5, 5'd5);

    // 4. Random writes (enabled about half the time) and random reads
    repeat (2000) begin
      write($urandom, $urandom, $urandom);      // extra bits are dropped to fit each port
      check($urandom, $urandom);
    end

    if (errors == 0) $display("PASS: tb_regfile (%0d checks)", checks);
    else             $display("FAIL: tb_regfile (%0d of %0d checks failed)", errors, checks);
    $finish;
  end
endmodule