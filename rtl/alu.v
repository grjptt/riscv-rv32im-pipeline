// =============================================================
// alu.v -- ALU for RV32I R/I-type ops, LUI, address generation
// =============================================================
`include "cpu_defines.vh"

module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_op,
    output reg  [31:0] result,
    output wire         zero
);
    wire signed [31:0] a_s = a;
    wire signed [31:0] b_s = b;
    wire [4:0] shamt = b[4:0];

    always @(*) begin
        case (alu_op)
            `ALU_ADD:   result = a + b;
            `ALU_SUB:   result = a - b;
            `ALU_XOR:   result = a ^ b;
            `ALU_OR:    result = a | b;
            `ALU_AND:   result = a & b;
            `ALU_SLL:   result = a << shamt;
            `ALU_SRL:   result = a >> shamt;
            `ALU_SRA:   result = a_s >>> shamt;
            `ALU_SLT:   result = {31'b0, (a_s < b_s)};
            `ALU_SLTU:  result = {31'b0, (a < b)};
            `ALU_PASSB: result = b;
            default:    result = 32'h0;
        endcase
    end

    assign zero = (result == 32'h0);
endmodule
