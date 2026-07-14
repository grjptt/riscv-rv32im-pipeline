// =============================================================
// id_ex_reg.v -- ID/EX pipeline register
// =============================================================
module id_ex_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        stall,     // hold current contents (divider busy)
    input  wire        flush,     // bubble in (load-use stall or branch squash)

    // data
    input  wire [31:0] pc_in,
    input  wire [31:0] pc_plus4_in,
    input  wire [31:0] rs1_data_in,
    input  wire [31:0] rs2_data_in,
    input  wire [31:0] imm_in,
    input  wire [4:0]  rs1_addr_in,
    input  wire [4:0]  rs2_addr_in,
    input  wire [4:0]  rd_addr_in,
    input  wire [2:0]  funct3_in,

    // control
    input  wire        reg_write_in,
    input  wire        mem_read_in,
    input  wire        mem_write_in,
    input  wire [1:0]  mem_to_reg_in,
    input  wire        alu_src_b_in,
    input  wire        alu_src_a_pc_in,
    input  wire [3:0]  alu_op_in,
    input  wire        branch_in,
    input  wire        jump_in,
    input  wire        jump_reg_in,
    input  wire        is_muldiv_in,
    input  wire [2:0]  muldiv_op_in,

    // ---- outputs ----
    output reg  [31:0] pc_out,
    output reg  [31:0] pc_plus4_out,
    output reg  [31:0] rs1_data_out,
    output reg  [31:0] rs2_data_out,
    output reg  [31:0] imm_out,
    output reg  [4:0]  rs1_addr_out,
    output reg  [4:0]  rs2_addr_out,
    output reg  [4:0]  rd_addr_out,
    output reg  [2:0]  funct3_out,

    output reg          reg_write_out,
    output reg          mem_read_out,
    output reg          mem_write_out,
    output reg  [1:0]   mem_to_reg_out,
    output reg          alu_src_b_out,
    output reg          alu_src_a_pc_out,
    output reg  [3:0]   alu_op_out,
    output reg          branch_out,
    output reg          jump_out,
    output reg          jump_reg_out,
    output reg          is_muldiv_out,
    output reg  [2:0]   muldiv_op_out
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n || flush) begin
            pc_out           <= 32'h0;
            pc_plus4_out     <= 32'h0;
            rs1_data_out     <= 32'h0;
            rs2_data_out     <= 32'h0;
            imm_out          <= 32'h0;
            rs1_addr_out     <= 5'h0;
            rs2_addr_out     <= 5'h0;
            rd_addr_out      <= 5'h0;
            funct3_out       <= 3'h0;

            reg_write_out    <= 1'b0;
            mem_read_out     <= 1'b0;
            mem_write_out    <= 1'b0;
            mem_to_reg_out   <= 2'b00;
            alu_src_b_out    <= 1'b0;
            alu_src_a_pc_out <= 1'b0;
            alu_op_out       <= 4'b0;
            branch_out       <= 1'b0;
            jump_out         <= 1'b0;
            jump_reg_out     <= 1'b0;
            is_muldiv_out    <= 1'b0;
            muldiv_op_out    <= 3'b0;
        end else if (stall) begin
            // freeze everything: same instruction stays parked in EX
            // while the divider grinds through its 32 cycles.
        end else begin
            pc_out           <= pc_in;
            pc_plus4_out     <= pc_plus4_in;
            rs1_data_out     <= rs1_data_in;
            rs2_data_out     <= rs2_data_in;
            imm_out          <= imm_in;
            rs1_addr_out     <= rs1_addr_in;
            rs2_addr_out     <= rs2_addr_in;
            rd_addr_out      <= rd_addr_in;
            funct3_out       <= funct3_in;

            reg_write_out    <= reg_write_in;
            mem_read_out     <= mem_read_in;
            mem_write_out    <= mem_write_in;
            mem_to_reg_out   <= mem_to_reg_in;
            alu_src_b_out    <= alu_src_b_in;
            alu_src_a_pc_out <= alu_src_a_pc_in;
            alu_op_out       <= alu_op_in;
            branch_out       <= branch_in;
            jump_out         <= jump_in;
            jump_reg_out     <= jump_reg_in;
            is_muldiv_out    <= is_muldiv_in;
            muldiv_op_out    <= muldiv_op_in;
        end
    end
endmodule
