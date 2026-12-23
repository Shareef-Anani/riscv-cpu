import cpu_pkg::*;
module cpu #(
    parameter int IMEM_WORDS = 2048,
    parameter int DMEM_WORDS = 2048
)(
    input logic clk,
    input logic rst,
    output logic [31:0] leds
);

// Signals

// program counter
logic [31:0] pc, pc_next, pc_plus4;
logic [31:0] instr;
logic [31:0] imm;
logic [31:0] rs1_val, rs2_val;
logic [31:0] alu_a, alu_b, alu_y;
logic [31:0] dmem_rdata, load_val;
logic [31:0] store_data;
// byte enable for dmem storing
logic [3:0] be;
logic [31:0] wb_val;
// branch condition
logic taken;
// address is in dmem
logic in_dmem;
logic [2:0] funct3;


// signals from decoder
logic reg_we, b_is_imm, mem_we, is_branch, is_jal, is_jalr, illegal;
a_sel_e a_sel;
alu_op_e alu_op;
imm_sel_e imm_sel;
wb_sel_e wb_sel;

assign funct3 = instr[14:12];

// PC logic
always_ff @(posedge clk) begin
    if (rst)
        pc <= '0;
    else
        pc <= pc_next;
end

assign pc_plus4 = pc + 32'd4;

// fetch instruction from imem
imem #(.WORDS(IMEM_WORDS)) u_imem (
    .addr(pc),
    .rdata(instr)
);

// decode instruction
decoder u_dec (
    .instr,
    .reg_we,
    .a_sel,
    .b_is_imm,
    .alu_op,
    .imm_sel,
    .mem_we,
    .wb_sel,
    .is_branch,
    .is_jal,
    .is_jalr,
    .illegal
);

imm_gen u_imm (
    .instr,
    .sel(imm_sel),
    .imm
);

regfile u_rf (
    .clk(clk),
    .we(reg_we),
    .rs1(instr[19:15]),
    .rs2(instr[24:20]),
    .rd(instr[11:7]),
    .wd(wb_val),
    .rd1(rs1_val),
    .rd2(rs2_val)
);

// ALU inputs
always_comb begin
    unique case (a_sel)
        A_PC: alu_a = pc;
        A_ZERO: alu_a = 32'b0;
        default: alu_a = rs1_val;
    endcase
end

assign alu_b = b_is_imm ? imm : rs2_val;

alu u_alu (
    .a(alu_a),
    .b(alu_b),
    .op(alu_op),
    .y(alu_y)
);

// branch condition
always_comb begin
    unique case (funct3)
        3'b000: taken = (rs1_val == rs2_val); // BEQ
        3'b001: taken = (rs1_val != rs2_val); // BNE
        3'b100: taken = ($signed(rs1_val) < $signed(rs2_val)); // BLT
        3'b101: taken = ($signed(rs1_val) >= $signed(rs2_val)); // BGE
        3'b110: taken = (rs1_val < rs2_val); // BLTU
        3'b111: taken = (rs1_val >= rs2_val); // BGEU
        default: taken = 1'b0;
    endcase
end

// next PC
always_comb begin
    if (is_jal || (is_branch && taken))
        pc_next = pc + imm;
    else if (is_jalr)
        pc_next = alu_y & ~32'd1;
    else
        pc_next = pc_plus4;
end

// store data and byte enable for dmem
always_comb begin
    unique case (funct3[1:0])
    2'b00: begin // byte
        be = 4'b0001 << alu_y[1:0];
        store_data = {4{rs2_val[7:0]}};
    end
    2'b01: begin // halfword
        be = 4'b0011 << alu_y[1:0];
        store_data = {2{rs2_val[15:0]}};
    end
    default: begin // word
        be = 4'b1111;
        store_data = rs2_val;
    end
    endcase
end

// address decoding for dmem
assign in_dmem = (alu_y[31:13] == 19'd1);

always_ff @(posedge clk) begin
    if (rst)
        leds <= '0;
    else if (mem_we && alu_y[31:13] == 19'd1) // write to dmem
        leds <=rs2_val;
end

dmem #(.WORDS(DMEM_WORDS)) u_dmem (
    .clk,
    .we (mem_we && in_dmem),
    .be,
    .addr (alu_y),
    .wdata (store_data),
    .rdata (dmem_rdata)
);

// load value selection
logic [7:0] load_byte;
logic[15:0] load_halfword;

assign load_byte = dmem_rdata[8*alu_y[1:0] +: 8];
assign load_halfword = dmem_rdata[16*alu_y[1] +: 16];

always_comb begin
    unique case (funct3)
        3'b000: load_val = {{24{load_byte[7]}}, load_byte};
        3'b001: load_val = {{16{load_halfword[15]}}, load_halfword};
        3'b100: load_val = {24'b0, load_byte};
        3'b101: load_val = {16'b0, load_halfword};
        default: load_val = dmem_rdata;
    endcase
end

// writeback value selection
always_comb begin
    unique case (wb_sel)
        WB_PC4: wb_val = pc_plus4;
        WB_MEM: wb_val = load_val;
        default: wb_val = alu_y;
    endcase
end

// assert alignment and legality of instructions
always @(posedge clk) begin
    if (!rst) begin
        assert(pc[1:0] == 2'b00) else $error("PC misaligned: %h", pc);
        assert(!illegal) else $error("Illegal instruction %h at pc %h", instr, pc);
    end
end

endmoduleimport cpu_pkg::*;
module cpu #(
    parameter int IMEM_WORDS = 2048,
    parameter int DMEM_WORDS = 2048
)(
    input logic clk,
    input logic rst,
    output logic [31:0] leds
);

// Signals

// program counter
logic [31:0] pc, pc_next, pc_plus4;
logic [31:0] instr;
logic [31:0] imm;
logic [31:0] rs1_val, rs2_val;
logic [31:0] alu_a, alu_b, alu_y;
logic [31:0] dmem_rdata, load_val;
logic [31:0] store_data;
// byte enable for dmem storing
logic [3:0] be;
logic [31:0] wb_val;
// branch condition
logic taken;
// address is in dmem
logic in_dmem;
logic [2:0] funct3;


// signals from decoder
logic reg_we, b_is_imm, mem_we, is_branch, is_jal, is_jalr, illegal;
a_sel_e a_sel;
alu_op_e alu_op;
imm_sel_e imm_sel;
wb_sel_e wb_sel;

assign funct3 = instr[14:12];

// PC logic
always_ff @(posedge clk) begin
    if (rst)
        pc <= '0;
    else
        pc <= pc_next;
end

assign pc_plus4 = pc + 32'd4;

// fetch instruction from imem
imem #(.WORDS(IMEM_WORDS)) u_imem (
    .addr(pc),
    .rdata(instr)
);

// decode instruction
decoder u_dec (
    .instr,
    .reg_we,
    .a_sel,
    .b_is_imm,
    .alu_op,
    .imm_sel,
    .mem_we,
    .wb_sel,
    .is_branch,
    .is_jal,
    .is_jalr,
    .illegal
);

imm_gen u_imm (
    .instr,
    .sel(imm_sel),
    .imm
);

regfile u_rf (
    .clk(clk),
    .we(reg_we),
    .rs1(instr[19:15]),
    .rs2(instr[24:20]),
    .rd(instr[11:7]),
    .wd(wb_val),
    .rd1(rs1_val),
    .rd2(rs2_val)
);

// ALU inputs
always_comb begin
    unique case (a_sel)
        A_PC: alu_a = pc;
        A_ZERO: alu_a = 32'b0;
        default: alu_a = rs1_val;
    endcase
end

assign alu_b = b_is_imm ? imm : rs2_val;

alu u_alu (
    .a(alu_a),
    .b(alu_b),
    .op(alu_op),
    .y(alu_y)
);

// branch condition
always_comb begin
    unique case (funct3)
        3'b000: taken = (rs1_val == rs2_val); // BEQ
        3'b001: taken = (rs1_val != rs2_val); // BNE
        3'b100: taken = ($signed(rs1_val) < $signed(rs2_val)); // BLT
        3'b101: taken = ($signed(rs1_val) >= $signed(rs2_val)); // BGE
        3'b110: taken = (rs1_val < rs2_val); // BLTU
        3'b111: taken = (rs1_val >= rs2_val); // BGEU
        default: taken = 1'b0;
    endcase
end

// next PC
always_comb begin
    if (is_jal || (is_branch && taken))
        pc_next = pc + imm;
    else if (is_jalr)
        pc_next = alu_y & ~32'd1;
    else
        pc_next = pc_plus4;
end

// store data and byte enable for dmem
always_comb begin
    unique case (funct3[1:0])
    2'b00: begin // byte
        be = 4'b0001 << alu_y[1:0];
        store_data = {4{rs2_val[7:0]}};
    end
    2'b01: begin // halfword
        be = 4'b0011 << alu_y[1:0];
        store_data = {2{rs2_val[15:0]}};
    end
    default: begin // word
        be = 4'b1111;
        store_data = rs2_val;
    end
    endcase
end

// address decoding for dmem
assign in_dmem = (alu_y[31:13] == 19'd1);

always_ff @(posedge clk) begin
    if (rst)
        leds <= '0;
    else if (mem_we && alu_y[31:13] == 19'd1) // write to dmem
        leds <=rs2_val;
end

dmem #(.WORDS(DMEM_WORDS)) u_dmem (
    .clk,
    .we (mem_we && in_dmem),
    .be,
    .addr (alu_y),
    .wdata (store_data),
    .rdata (dmem_rdata)
);

// load value selection
logic [7:0] load_byte;
logic[15:0] load_halfword;

assign load_byte = dmem_rdata[8*alu_y[1:0] +: 8];
assign load_halfword = dmem_rdata[16*alu_y[1] +: 16];

always_comb begin
    unique case (funct3)
        3'b000: load_val = {{24{load_byte[7]}}, load_byte};
        3'b001: load_val = {{16{load_halfword[15]}}, load_halfword};
        3'b100: load_val = {24'b0, load_byte};
        3'b101: load_val = {16'b0, load_halfword};
        default: load_val = dmem_rdata;
    endcase
end

// writeback value selection
always_comb begin
    unique case (wb_sel)
        WB_PC4: wb_val = pc_plus4;
        WB_MEM: wb_val = load_val;
        default: wb_val = alu_y;
    endcase
end

// assert alignment and legality of instructions
always @(posedge clk) begin
    if (!rst) begin
        assert(pc[1:0] == 2'b00) else $error("PC misaligned: %h", pc);
        assert(!illegal) else $error("Illegal instruction %h at pc %h", instr, pc);
    end
end

endmodule
