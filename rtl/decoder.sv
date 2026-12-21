module decoder
  import cpu_pkg::*;
  (
    input logic [31:0] instr,
    output logic reg_we,
    output a_sel_e a_sel,
    output logic b_is_imm,
    output alu_op_e alu_op,
    output imm_sel_e imm_sel,
    output logic mem_we,
    output wb_sel_e wb_sel,
    output logic is_branch,
    output logic is_jal,
    output logic is_jalr,
    output logic illegal
  );

    logic [2:0] funct3;
    assign funct3 = instr[14:12];

    // ALU operation for OP and OP-IMM
    function automatic alu_op_e funct3_to_alu(input logic [2:0] f3, input logic alt);
        unique case (f3)
            3'b000: return alt ? ALU_SUB : ALU_ADD;
            3'b001: return ALU_SLL;
            3'b010: return ALU_SLT;
            3'b011: return ALU_SLTU;
            3'b100: return ALU_XOR;
            3'b101: return alt ? ALU_SRA : ALU_SRL;
            3'b110: return ALU_OR;
            default: return ALU_AND;
        endcase
    endfunction

    always_comb begin
        // Default values
        reg_we     = 1'b0;
        a_sel      = A_RS1;
        b_is_imm   = 1'b0;
        alu_op     = ALU_ADD;
        imm_sel    = IMM_I;
        mem_we     = 1'b0;
        wb_sel     = WB_ALU;
        is_branch  = 1'b0;
        is_jal     = 1'b0;
        is_jalr    = 1'b0;
        illegal    = 1'b0;

        unique case (instr[6:0])
            OP_LUI:    begin reg_we = 1'b1; b_is_imm = 1'b1; imm_sel = IMM_U; alu_op = ALU_PASS_B; end
            OP_AUIPC:  begin reg_we = 1'b1; a_sel = A_PC; b_is_imm = 1'b1; imm_sel = IMM_U; end
            OP_JAL:    begin reg_we = 1'b1; imm_sel = IMM_J; wb_sel = WB_PC4; is_jal = 1'b1; end
            OP_JALR:   begin reg_we = 1'b1; b_is_imm = 1'b1; imm_sel = IMM_I; wb_sel = WB_PC4; is_jalr = 1'b1; end
            OP_BRANCH: begin imm_sel = IMM_B; is_branch = 1'b1; end
            OP_LOAD:   begin reg_we = 1'b1; b_is_imm = 1'b1; imm_sel = IMM_I; wb_sel = WB_MEM; end
            OP_STORE:  begin mem_we = 1'b1; b_is_imm = 1'b1; imm_sel = IMM_S; end
            OP_IMM:    begin reg_we = 1'b1; b_is_imm = 1'b1; imm_sel = IMM_I;
                             alu_op = funct3_to_alu(funct3, (funct3 == 3'b101) && instr[30]); end
            OP_REG:    begin reg_we = 1'b1; alu_op = funct3_to_alu(funct3, instr[30]); end
            default:   illegal = 1'b1;
        endcase
    end
endmodule
