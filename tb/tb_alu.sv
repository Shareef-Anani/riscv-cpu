`timescale 1ns/1ps
// Self-checking ALU test: directed edge cases + 10,000 random vectors per operation.
module tb_alu;
  import cpu_pkg::*;

  logic [31:0] a, b, y;
  alu_op_e     op;
  int          errors = 0, checks = 0;

  alu dut (.a(a), .b(b), .op(op), .y(y));

  // Reference model: what the ALU *should* return. Written independently of alu.sv.
  function automatic logic [31:0] model(input alu_op_e op, input logic [31:0] a, input logic [31:0] b);
    case (op)
      ALU_ADD:    return a + b;
      ALU_SUB:    return a - b;
      ALU_SLL:    return a << b[4:0];
      ALU_SLT:    return ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
      ALU_SLTU:   return (a < b) ? 32'd1 : 32'd0;
      ALU_XOR:    return a ^ b;
      ALU_SRL:    return a >> b[4:0];
      ALU_SRA:    return $signed(a) >>> b[4:0];
      ALU_OR:     return a | b;
      ALU_AND:    return a & b;
      ALU_PASS_B: return b;
      default:    return 'x;
    endcase
  endfunction

  task automatic check(input alu_op_e o, input logic [31:0] x, input logic [31:0] z);
    op = o; a = x; b = z;
    #1;                                          // let the combinational logic settle
    checks++;
    if (y !== model(o, x, z)) begin
      errors++;
      if (errors <= 10) $display("FAIL op=%s a=%h b=%h: got %h, expected %h", o.name(), x, z, y, model(o, x, z));
    end
  endtask

  logic [31:0] edge_vals [0:5];                  // values where ALU bugs usually hide

  initial begin
    edge_vals[0] = 32'h0;          edge_vals[1] = 32'h1;          edge_vals[2] = 32'hFFFF_FFFF;
    edge_vals[3] = 32'h7FFF_FFFF;  edge_vals[4] = 32'h8000_0000;  edge_vals[5] = 32'd31;
    for (int k = 0; k <= ALU_PASS_B; k++) begin
      for (int i = 0; i < 6; i++)
        for (int j = 0; j < 6; j++) check(alu_op_e'(k), edge_vals[i], edge_vals[j]);
      repeat (10_000) check(alu_op_e'(k), $urandom, $urandom);
    end
    if (errors == 0) $display("PASS: tb_alu (%0d checks)", checks);
    else             $display("FAIL: tb_alu (%0d of %0d checks failed)", errors, checks);
    $finish;
  end
endmodule