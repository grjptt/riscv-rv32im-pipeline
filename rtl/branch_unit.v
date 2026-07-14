// =============================================================
// branch_unit.v -- Branch comparator, resolved in EX stage
// Uses the (possibly forwarded) rs1/rs2 values, not raw ALU output,
// so branches see up-to-date operands just like everything else.
// =============================================================
module branch_unit (
    input  wire [31:0] rs1,
    input  wire [31:0] rs2,
    input  wire [2:0]  funct3,
    input  wire        branch,      // is this a branch instruction
    output reg          taken
);
    wire signed [31:0] rs1_s = rs1;
    wire signed [31:0] rs2_s = rs2;

    always @(*) begin
        taken = 1'b0;
        if (branch) begin
            case (funct3)
                3'b000: taken = (rs1 == rs2);        // BEQ
                3'b001: taken = (rs1 != rs2);        // BNE
                3'b100: taken = (rs1_s <  rs2_s);    // BLT
                3'b101: taken = (rs1_s >= rs2_s);    // BGE
                3'b110: taken = (rs1  <  rs2);       // BLTU
                3'b111: taken = (rs1  >= rs2);       // BGEU
                default: taken = 1'b0;
            endcase
        end
    end
endmodule
