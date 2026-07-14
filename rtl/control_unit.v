// =============================================================
// control_unit.v -- Main instruction decoder
// Covers full RV32I base ISA + RV32M multiply/divide extension.
// =============================================================
`include "cpu_defines.vh"

module control_unit (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,

    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg  [1:0] mem_to_reg,   // WB_ALU / WB_MEM / WB_PC4
    output reg        alu_src_b,    // 0 = rs2, 1 = immediate
    output reg        alu_src_a_pc, // 1 = operand A is PC (AUIPC)
    output reg  [3:0] alu_op,
    output reg  [2:0] imm_sel,
    output reg        branch,       // is a conditional branch
    output reg        jump,         // JAL
    output reg        jump_reg,     // JALR
    output reg        is_muldiv,    // RV32M instruction
    output reg  [2:0] muldiv_op,
    output reg        illegal
);
    wire funct7_5 = funct7[5];   // bit 30 of instruction: distinguishes SUB/SRA, and is 0 for MULDIV block... actually MULDIV uses funct7=0000001

    always @(*) begin
        // defaults (NOP / safe values)
        reg_write    = 1'b0;
        mem_read     = 1'b0;
        mem_write    = 1'b0;
        mem_to_reg   = `WB_ALU;
        alu_src_b    = 1'b0;
        alu_src_a_pc = 1'b0;
        alu_op       = `ALU_ADD;
        imm_sel      = `IMM_I;
        branch       = 1'b0;
        jump         = 1'b0;
        jump_reg     = 1'b0;
        is_muldiv    = 1'b0;
        muldiv_op    = `MD_MUL;
        illegal      = 1'b0;

        case (opcode)
            // ---------------- R-type: ALU or MULDIV ----------------
            `OP_RTYPE: begin
                reg_write = 1'b1;
                alu_src_b = 1'b0;
                if (funct7 == 7'b0000001) begin
                    // RV32M
                    is_muldiv = 1'b1;
                    muldiv_op = funct3; // encodes MUL/MULH/.../REMU directly (000-111)
                end else begin
                    case (funct3)
                        3'b000: alu_op = funct7_5 ? `ALU_SUB : `ALU_ADD;
                        3'b001: alu_op = `ALU_SLL;
                        3'b010: alu_op = `ALU_SLT;
                        3'b011: alu_op = `ALU_SLTU;
                        3'b100: alu_op = `ALU_XOR;
                        3'b101: alu_op = funct7_5 ? `ALU_SRA : `ALU_SRL;
                        3'b110: alu_op = `ALU_OR;
                        3'b111: alu_op = `ALU_AND;
                        default: illegal = 1'b1;
                    endcase
                end
            end

            // ---------------- I-type ALU ----------------
            `OP_ITYPE: begin
                reg_write = 1'b1;
                alu_src_b = 1'b1;
                imm_sel   = `IMM_I;
                case (funct3)
                    3'b000: alu_op = `ALU_ADD;                       // ADDI
                    3'b010: alu_op = `ALU_SLT;                       // SLTI
                    3'b011: alu_op = `ALU_SLTU;                      // SLTIU
                    3'b100: alu_op = `ALU_XOR;                       // XORI
                    3'b110: alu_op = `ALU_OR;                        // ORI
                    3'b111: alu_op = `ALU_AND;                       // ANDI
                    3'b001: alu_op = `ALU_SLL;                       // SLLI
                    3'b101: alu_op = funct7_5 ? `ALU_SRA : `ALU_SRL; // SRLI/SRAI
                    default: illegal = 1'b1;
                endcase
            end

            // ---------------- Loads ----------------
            `OP_LOAD: begin
                reg_write  = 1'b1;
                mem_read   = 1'b1;
                alu_src_b  = 1'b1;
                imm_sel    = `IMM_I;
                alu_op     = `ALU_ADD;
                mem_to_reg = `WB_MEM;
            end

            // ---------------- Stores ----------------
            `OP_STORE: begin
                mem_write = 1'b1;
                alu_src_b = 1'b1;
                imm_sel   = `IMM_S;
                alu_op    = `ALU_ADD;
            end

            // ---------------- Branches ----------------
            `OP_BRANCH: begin
                branch  = 1'b1;
                imm_sel = `IMM_B;
                alu_op  = `ALU_SUB; // unused by branch compare itself
            end

            // ---------------- JAL ----------------
            `OP_JAL: begin
                reg_write  = 1'b1;
                jump       = 1'b1;
                imm_sel    = `IMM_J;
                mem_to_reg = `WB_PC4;
            end

            // ---------------- JALR ----------------
            `OP_JALR: begin
                reg_write  = 1'b1;
                jump_reg   = 1'b1;
                alu_src_b  = 1'b1;
                imm_sel    = `IMM_I;
                alu_op     = `ALU_ADD; // rs1 + imm, LSB cleared downstream
                mem_to_reg = `WB_PC4;
            end

            // ---------------- LUI ----------------
            `OP_LUI: begin
                reg_write = 1'b1;
                alu_src_b = 1'b1;
                imm_sel   = `IMM_U;
                alu_op    = `ALU_PASSB;
            end

            // ---------------- AUIPC ----------------
            `OP_AUIPC: begin
                reg_write    = 1'b1;
                alu_src_b    = 1'b1;
                alu_src_a_pc = 1'b1;
                imm_sel      = `IMM_U;
                alu_op       = `ALU_ADD;
            end

            // ---------------- SYSTEM (ECALL/EBREAK) treated as NOP ----------------
            `OP_SYSTEM: begin
                // no architectural effect in this core (no CSR/trap unit yet)
            end

            default: illegal = 1'b1;
        endcase
    end
endmodule
