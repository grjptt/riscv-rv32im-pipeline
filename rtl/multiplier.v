// =============================================================
// multiplier.v -- MUL / MULH / MULHSU / MULHU
// Single-cycle combinational multiply (synthesizes to a DSP/mult
// array on FPGA/ASIC; fine for this pipeline depth).
// =============================================================
`include "cpu_defines.vh"

module multiplier (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [2:0]  op,        // MD_MUL / MD_MULH / MD_MULHSU / MD_MULHU
    output reg  [31:0] result
);
    wire signed [63:0] ss = $signed(a) * $signed(b);
    wire        [63:0] uu = a * b;

    // MULHSU: rs1 signed, rs2 unsigned
    wire signed [64:0] a_ext = {{33{a[31]}}, a};      // sign-extend a to 65 bits
    wire        [64:0] b_ext = {33'b0, b};             // zero-extend b to 65 bits
    wire signed [64:0] su_prod = a_ext * $signed(b_ext);

    always @(*) begin
        case (op)
            `MD_MUL:    result = ss[31:0];
            `MD_MULH:   result = ss[63:32];
            `MD_MULHU:  result = uu[63:32];
            `MD_MULHSU: result = su_prod[63:32];
            default:    result = 32'h0;
        endcase
    end
endmodule
