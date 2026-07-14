`include "cpu_defines.vh"
module forwarding_unit (
    input  wire [4:0] id_ex_rs1,
    input  wire [4:0] id_ex_rs2,
    input  wire [4:0] ex_mem_rd,
    input  wire        ex_mem_reg_write,
    input  wire [4:0] mem_wb_rd,
    input  wire        mem_wb_reg_write,
    output reg  [1:0]  fwd_a,
    output reg  [1:0]  fwd_b
);
    always @(*) begin
        fwd_a = `FWD_NONE;
        if (ex_mem_reg_write && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_ex_rs1))
            fwd_a = `FWD_EXMEM;
        else if (mem_wb_reg_write && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rs1))
            fwd_a = `FWD_MEMWB;

        fwd_b = `FWD_NONE;
        if (ex_mem_reg_write && (ex_mem_rd != 5'd0) && (ex_mem_rd == id_ex_rs2))
            fwd_b = `FWD_EXMEM;
        else if (mem_wb_reg_write && (mem_wb_rd != 5'd0) && (mem_wb_rd == id_ex_rs2))
            fwd_b = `FWD_MEMWB;
    end
endmodule
