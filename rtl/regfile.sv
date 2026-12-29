module regfile
    (
        input logic clk,
        input logic we,
        input logic [4:0] rs1, rs2, rd,
        input logic [31:0] wd,
        output logic [31:0] rd1, rd2
    );
    
        logic [31:0] regs[31:0];
        initial for (int i = 0; i < 32; i++) regs[i] = '0;
        always_ff @(posedge clk)
            if (we && rd != 5'd0) regs[rd] <= wd;
        assign rd1 = (rs1 == 5'd0) ? '0 : regs[rs1];
        assign rd2 = (rs2 == 5'd0) ? '0 : regs[rs2];
endmodule
