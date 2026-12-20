module alu
  import cpu_pkg::*;
(
    input  logic [31:0] a,
    input  logic [31:0] b,
    input  alu_op_e    op, // ALU operation
    output logic [31:0] y // 32-bit output
);
always @(*) begin
   case (op)
       ALU_ADD: y = a + b; // Add
       ALU_SUB: y = a - b; // Subtract

       ALU_SLL: y = a << b[4:0]; // Shift left logical
       ALU_SRL: y = a >> b[4:0]; // Shift right logical
       ALU_SRA: y = $signed(a) >>> b[4:0]; // Shift right arithmetic

       ALU_SLT: y = ($signed(a) < $signed(b)) ? 32'b1 : 32'b0; // 1 if a < b (signed), else 0
       ALU_SLTU: y = (a < b) ? 32'b1 : 32'b0; // 1 if a < b (unsigned), else 0

       ALU_OR: y = a | b; //  OR
       ALU_AND: y = a & b; //  AND
       ALU_XOR: y = a ^ b; //  XOR
       
       ALU_PASS_B: y = b; // Pass B
       
       default: y = '0; // Default (0 output)
   endcase
end
endmodule