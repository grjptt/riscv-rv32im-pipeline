// =============================================================
// cpu_defines.vh -- shared encodings for RV32IM CPU
// =============================================================
`ifndef CPU_DEFINES_VH
`define CPU_DEFINES_VH

// ---------------- Opcodes (inst[6:0]) ----------------
`define OP_RTYPE   7'b0110011  // R-type: ADD/SUB/AND/OR/... + MUL/DIV
`define OP_ITYPE   7'b0010011  // I-type ALU: ADDI/ANDI/...
`define OP_LOAD    7'b0000011  // LB/LH/LW/LBU/LHU
`define OP_STORE   7'b0100011  // SB/SH/SW
`define OP_BRANCH  7'b1100011  // BEQ/BNE/BLT/BGE/BLTU/BGEU
`define OP_JAL     7'b1101111
`define OP_JALR    7'b1100111
`define OP_LUI     7'b0110111
`define OP_AUIPC   7'b0010111
`define OP_SYSTEM  7'b1110011  // ECALL/EBREAK (treated as NOP here)

// ---------------- ALU operation codes ----------------
`define ALU_ADD   4'b0000
`define ALU_SUB   4'b0001
`define ALU_XOR   4'b0010
`define ALU_OR    4'b0011
`define ALU_AND   4'b0100
`define ALU_SLL   4'b0101
`define ALU_SRL   4'b0110
`define ALU_SRA   4'b0111
`define ALU_SLT   4'b1000
`define ALU_SLTU  4'b1001
`define ALU_PASSB 4'b1010   // result = operand B  (used for LUI)

// ---------------- Writeback source select ----------------
`define WB_ALU   2'b00
`define WB_MEM   2'b01
`define WB_PC4   2'b10

// ---------------- Immediate format select ----------------
`define IMM_I 3'b000
`define IMM_S 3'b001
`define IMM_B 3'b010
`define IMM_U 3'b011
`define IMM_J 3'b100

// ---------------- RV32M op select ----------------
`define MD_MUL     3'b000
`define MD_MULH    3'b001
`define MD_MULHSU  3'b010
`define MD_MULHU   3'b011
`define MD_DIV     3'b100
`define MD_DIVU    3'b101
`define MD_REM     3'b110
`define MD_REMU    3'b111

// ---------------- Forwarding-mux select ----------------
`define FWD_NONE  2'b00   // use register-file value
`define FWD_EXMEM 2'b01   // forward from EX/MEM latch
`define FWD_MEMWB 2'b10   // forward from MEM/WB latch

`endif
