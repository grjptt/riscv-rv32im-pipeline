// =============================================================
// muldiv_unit.v -- RV32M execution unit
// Wraps the combinational multiplier and the multi-cycle divider,
// selects between them, and exposes `busy` so hazard_unit can
// stall the pipeline while a divide is in flight. `busy` drops to
// 0 on the exact cycle the result becomes valid, so the same clock
// edge that un-stalls ID/EX is the edge that lets EX/MEM latch the
// correct result -- no bubble accidentally eats the answer.
// =============================================================
`include "cpu_defines.vh"

module muldiv_unit (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        valid,      // this EX-stage instr is a MULDIV op
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [2:0]  op,
    output wire [31:0] result,
    output wire         busy
);
    wire is_div = op[2]; // MD_DIV/DIVU/REM/REMU = 3'b1xx, MUL family = 3'b0xx

    wire [31:0] mul_result;
    multiplier u_mul (
        .a      (a),
        .b      (b),
        .op     (op),
        .result (mul_result)
    );

    wire [31:0] div_result;
    wire        div_busy, div_done;
    reg         started;
    wire        start_r = valid && is_div && !started && !div_busy && !div_done;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            started <= 1'b0;
        else if (!valid || !is_div || div_done)
            started <= 1'b0;
        else if (start_r)
            started <= 1'b1;
    end

    divider u_div (
        .clk    (clk),
        .rst_n  (rst_n),
        .start  (start_r),
        .a      (a),
        .b      (b),
        .op     (op),
        .result (div_result),
        .busy   (div_busy),
        .done   (div_done)
    );

    assign busy   = valid && is_div && !div_done && (div_busy || start_r);
    assign result = is_div ? div_result : mul_result;
endmodule
