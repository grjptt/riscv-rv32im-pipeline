// =============================================================
// cpu_top.v -- RV32IM 5-stage pipelined CPU top level
// IF -> ID -> EX -> MEM -> WB
// Full RV32I base ISA + RV32M multiply/divide, forwarding for all
// back-to-back ALU RAW hazards, 1-cycle stall for load-use, 32-cycle
// stall for divide, branches resolved in EX (2-cycle flush penalty).
// =============================================================
`include "cpu_defines.vh"

module cpu_top #(
    parameter IMEM_INIT = "",
    parameter IMEM_WORDS = 4096,
    parameter DMEM_BYTES = 16384
) (
    input  wire clk,
    input  wire rst_n
);
    // ================= IF stage =================
    wire [31:0] pc_current, pc_next;
    wire [31:0] pc_plus4_if = pc_current + 32'd4;
    wire [31:0] instr_if;

    wire        pc_write;
    wire        branch_taken_ex;
    wire [31:0] branch_target_ex;

    assign pc_next = branch_taken_ex ? branch_target_ex : pc_plus4_if;

    pc_reg u_pc (
        .clk      (clk),
        .rst_n    (rst_n),
        .pc_write (pc_write),
        .pc_next  (pc_next),
        .pc_out   (pc_current)
    );

    instr_mem #(.MEM_WORDS(IMEM_WORDS), .INIT_FILE(IMEM_INIT)) u_imem (
        .addr  (pc_current),
        .instr (instr_if)
    );

    // ================= IF/ID =================
    wire        if_id_stall, if_id_flush;
    wire [31:0] if_id_instr, if_id_pc, if_id_pc4;

    if_id_reg u_if_id (
        .clk          (clk),
        .rst_n        (rst_n),
        .stall        (if_id_stall),
        .flush        (if_id_flush),
        .instr_in     (instr_if),
        .pc_in        (pc_current),
        .pc_plus4_in  (pc_plus4_if),
        .instr_out    (if_id_instr),
        .pc_out       (if_id_pc),
        .pc_plus4_out (if_id_pc4)
    );

    // ================= ID stage =================
    wire [6:0] opcode = if_id_instr[6:0];
    wire [4:0] rd_id  = if_id_instr[11:7];
    wire [2:0] funct3 = if_id_instr[14:12];
    wire [4:0] rs1_id = if_id_instr[19:15];
    wire [4:0] rs2_id = if_id_instr[24:20];
    wire [6:0] funct7 = if_id_instr[31:25];

    wire        reg_write_id, mem_read_id, mem_write_id;
    wire [1:0]  mem_to_reg_id;
    wire        alu_src_b_id, alu_src_a_pc_id;
    wire [3:0]  alu_op_id;
    wire [2:0]  imm_sel_id;
    wire        branch_id, jump_id, jump_reg_id;
    wire        is_muldiv_id;
    wire [2:0]  muldiv_op_id;
    wire        illegal_id;

    control_unit u_ctrl (
        .opcode       (opcode),
        .funct3       (funct3),
        .funct7       (funct7),
        .reg_write    (reg_write_id),
        .mem_read     (mem_read_id),
        .mem_write    (mem_write_id),
        .mem_to_reg   (mem_to_reg_id),
        .alu_src_b    (alu_src_b_id),
        .alu_src_a_pc (alu_src_a_pc_id),
        .alu_op       (alu_op_id),
        .imm_sel      (imm_sel_id),
        .branch       (branch_id),
        .jump         (jump_id),
        .jump_reg     (jump_reg_id),
        .is_muldiv    (is_muldiv_id),
        .muldiv_op    (muldiv_op_id),
        .illegal      (illegal_id)
    );

    wire [31:0] imm_id;
    imm_gen u_immgen (
        .instr   (if_id_instr),
        .imm_sel (imm_sel_id),
        .imm_out (imm_id)
    );

    wire [31:0] rs1_data_id, rs2_data_id;
    wire        wb_reg_write;
    wire [4:0]  wb_rd_addr;
    wire [31:0] wb_write_data;

    reg_file u_rf (
        .clk      (clk),
        .rst_n    (rst_n),
        .rs1_addr (rs1_id),
        .rs2_addr (rs2_id),
        .rs1_data (rs1_data_id),
        .rs2_data (rs2_data_id),
        .we       (wb_reg_write),
        .rd_addr  (wb_rd_addr),
        .rd_data  (wb_write_data)
    );

    // ================= Hazard detection =================
    wire        id_ex_stall, id_ex_flush, ex_mem_flush_w;
    wire        id_ex_mem_read_o;
    wire [4:0]  id_ex_rd_o;
    wire        muldiv_busy;

    hazard_unit u_hazard (
        .id_ex_mem_read (id_ex_mem_read_o),
        .id_ex_rd       (id_ex_rd_o),
        .if_id_rs1      (rs1_id),
        .if_id_rs2      (rs2_id),
        .muldiv_busy    (muldiv_busy),
        .branch_taken   (redirect_taken),
        .pc_write       (pc_write),
        .if_id_stall    (if_id_stall),
        .if_id_flush    (if_id_flush),
        .id_ex_stall    (id_ex_stall),
        .id_ex_flush    (id_ex_flush),
        .ex_mem_flush   (ex_mem_flush_w)
    );

    // ================= ID/EX =================
    wire [31:0] idex_pc, idex_pc4, idex_rs1, idex_rs2, idex_imm;
    wire [4:0]  idex_rs1_addr, idex_rs2_addr, idex_rd_addr;
    wire [2:0]  idex_funct3;
    wire        idex_reg_write, idex_mem_read, idex_mem_write;
    wire [1:0]  idex_mem_to_reg;
    wire        idex_alu_src_b, idex_alu_src_a_pc;
    wire [3:0]  idex_alu_op;
    wire        idex_branch, idex_jump, idex_jump_reg;
    wire        idex_is_muldiv;
    wire [2:0]  idex_muldiv_op;

    id_ex_reg u_id_ex (
        .clk (clk), .rst_n(rst_n), .stall(id_ex_stall), .flush(id_ex_flush),
        .pc_in(if_id_pc), .pc_plus4_in(if_id_pc4),
        .rs1_data_in(rs1_data_id), .rs2_data_in(rs2_data_id), .imm_in(imm_id),
        .rs1_addr_in(rs1_id), .rs2_addr_in(rs2_id), .rd_addr_in(rd_id), .funct3_in(funct3),
        .reg_write_in(reg_write_id), .mem_read_in(mem_read_id), .mem_write_in(mem_write_id),
        .mem_to_reg_in(mem_to_reg_id), .alu_src_b_in(alu_src_b_id), .alu_src_a_pc_in(alu_src_a_pc_id),
        .alu_op_in(alu_op_id), .branch_in(branch_id), .jump_in(jump_id), .jump_reg_in(jump_reg_id),
        .is_muldiv_in(is_muldiv_id), .muldiv_op_in(muldiv_op_id),

        .pc_out(idex_pc), .pc_plus4_out(idex_pc4),
        .rs1_data_out(idex_rs1), .rs2_data_out(idex_rs2), .imm_out(idex_imm),
        .rs1_addr_out(idex_rs1_addr), .rs2_addr_out(idex_rs2_addr), .rd_addr_out(idex_rd_addr),
        .funct3_out(idex_funct3),
        .reg_write_out(idex_reg_write), .mem_read_out(idex_mem_read), .mem_write_out(idex_mem_write),
        .mem_to_reg_out(idex_mem_to_reg), .alu_src_b_out(idex_alu_src_b), .alu_src_a_pc_out(idex_alu_src_a_pc),
        .alu_op_out(idex_alu_op), .branch_out(idex_branch), .jump_out(idex_jump), .jump_reg_out(idex_jump_reg),
        .is_muldiv_out(idex_is_muldiv), .muldiv_op_out(idex_muldiv_op)
    );

    assign id_ex_mem_read_o = idex_mem_read;
    assign id_ex_rd_o       = idex_rd_addr;

    // ================= EX stage =================
    wire [1:0] fwd_a, fwd_b;
    wire [4:0]  exmem_rd_o;
    wire        exmem_reg_write_o;
    wire [4:0]  memwb_rd_o;
    wire        memwb_reg_write_o;
    wire [31:0] exmem_alu_result_o;

    forwarding_unit u_fwd (
        .id_ex_rs1        (idex_rs1_addr),
        .id_ex_rs2        (idex_rs2_addr),
        .ex_mem_rd        (exmem_rd_o),
        .ex_mem_reg_write (exmem_reg_write_o),
        .mem_wb_rd        (memwb_rd_o),
        .mem_wb_reg_write (memwb_reg_write_o),
        .fwd_a            (fwd_a),
        .fwd_b            (fwd_b)
    );

    wire [31:0] fwd_rs1_val =
        (fwd_a == `FWD_EXMEM) ? exmem_alu_result_o :
        (fwd_a == `FWD_MEMWB) ? wb_write_data : idex_rs1;

    wire [31:0] fwd_rs2_val =
        (fwd_b == `FWD_EXMEM) ? exmem_alu_result_o :
        (fwd_b == `FWD_MEMWB) ? wb_write_data : idex_rs2;

    wire [31:0] alu_op_a = idex_alu_src_a_pc ? idex_pc : fwd_rs1_val;
    wire [31:0] alu_op_b = idex_alu_src_b ? idex_imm : fwd_rs2_val;

    wire [31:0] alu_result_ex;
    wire        alu_zero_ex;
    alu u_alu (
        .a       (alu_op_a),
        .b       (alu_op_b),
        .alu_op  (idex_alu_op),
        .result  (alu_result_ex),
        .zero    (alu_zero_ex)
    );

    wire [31:0] muldiv_result_ex;
    muldiv_unit u_muldiv (
        .clk    (clk),
        .rst_n  (rst_n),
        .valid  (idex_is_muldiv),
        .a      (fwd_rs1_val),
        .b      (fwd_rs2_val),
        .op     (idex_muldiv_op),
        .result (muldiv_result_ex),
        .busy   (muldiv_busy)
    );

    wire [31:0] ex_result = idex_is_muldiv ? muldiv_result_ex : alu_result_ex;

    wire branch_cond_taken;
    branch_unit u_branch (
        .rs1    (fwd_rs1_val),
        .rs2    (fwd_rs2_val),
        .funct3 (idex_funct3),
        .branch (idex_branch),
        .taken  (branch_cond_taken)
    );

    wire [31:0] branch_target_val = idex_pc + idex_imm;          // BEQ/.../JAL target
    wire [31:0] jalr_target_val   = (fwd_rs1_val + idex_imm) & 32'hFFFF_FFFE;

    wire redirect_taken = branch_cond_taken || idex_jump || idex_jump_reg;
    assign branch_taken_ex  = redirect_taken;
    assign branch_target_ex = idex_jump_reg ? jalr_target_val : branch_target_val;

    // ================= EX/MEM =================
    wire [31:0] exmem_pc4_o, exmem_store_data_o;
    wire [2:0]  exmem_funct3_o;
    wire        exmem_mem_read_o, exmem_mem_write_o;
    wire [1:0]  exmem_mem_to_reg_o;

    ex_mem_reg u_ex_mem (
        .clk (clk), .rst_n(rst_n), .flush(ex_mem_flush_w),
        .alu_result_in  (ex_result),
        .pc_plus4_in    (idex_pc4),
        .store_data_in  (fwd_rs2_val),
        .rd_addr_in     (idex_rd_addr),
        .funct3_in      (idex_funct3),
        .reg_write_in   (idex_reg_write),
        .mem_read_in    (idex_mem_read),
        .mem_write_in   (idex_mem_write),
        .mem_to_reg_in  (idex_mem_to_reg),

        .alu_result_out (exmem_alu_result_o),
        .pc_plus4_out   (exmem_pc4_o),
        .store_data_out (exmem_store_data_o),
        .rd_addr_out    (exmem_rd_o),
        .funct3_out     (exmem_funct3_o),
        .reg_write_out  (exmem_reg_write_o),
        .mem_read_out   (exmem_mem_read_o),
        .mem_write_out  (exmem_mem_write_o),
        .mem_to_reg_out (exmem_mem_to_reg_o)
    );

    // ================= MEM stage =================
    wire [31:0] mem_read_data_o;
    data_mem #(.MEM_BYTES(DMEM_BYTES)) u_dmem (
        .clk        (clk),
        .addr       (exmem_alu_result_o),
        .mem_read   (exmem_mem_read_o),
        .mem_write  (exmem_mem_write_o),
        .funct3     (exmem_funct3_o),
        .write_data (exmem_store_data_o),
        .read_data  (mem_read_data_o)
    );

    // ================= MEM/WB =================
    wire [31:0] memwb_alu_result_o, memwb_mem_data_o, memwb_pc4_o;
    wire [1:0]  memwb_mem_to_reg_o;

    mem_wb_reg u_mem_wb (
        .clk (clk), .rst_n(rst_n),
        .alu_result_in (exmem_alu_result_o),
        .mem_data_in   (mem_read_data_o),
        .pc_plus4_in   (exmem_pc4_o),
        .rd_addr_in    (exmem_rd_o),
        .reg_write_in  (exmem_reg_write_o),
        .mem_to_reg_in (exmem_mem_to_reg_o),

        .alu_result_out (memwb_alu_result_o),
        .mem_data_out   (memwb_mem_data_o),
        .pc_plus4_out   (memwb_pc4_o),
        .rd_addr_out    (memwb_rd_o),
        .reg_write_out  (memwb_reg_write_o),
        .mem_to_reg_out (memwb_mem_to_reg_o)
    );

    // ================= WB stage =================
    reg [31:0] wb_mux_r;
    always @(*) begin
        case (memwb_mem_to_reg_o)
            `WB_ALU: wb_mux_r = memwb_alu_result_o;
            `WB_MEM: wb_mux_r = memwb_mem_data_o;
            `WB_PC4: wb_mux_r = memwb_pc4_o;
            default: wb_mux_r = memwb_alu_result_o;
        endcase
    end
    assign wb_write_data = wb_mux_r;
    assign wb_reg_write  = memwb_reg_write_o;
    assign wb_rd_addr    = memwb_rd_o;

endmodule
