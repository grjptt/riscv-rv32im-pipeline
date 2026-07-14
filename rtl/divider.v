// =============================================================
// divider.v -- DIV / DIVU / REM / REMU
// Simple 32-cycle radix-2 restoring divider. The div-by-zero and
// signed-overflow shortcuts take the *same* number of pipeline
// handshake cycles as the iterative path (they just skip the 32
// shift-subtract steps) so back-to-back divide instructions can
// never race the busy/done handshake.
// =============================================================
`include "cpu_defines.vh"

module divider (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,      // pulse when a new div/rem enters EX
    input  wire [31:0] a,          // dividend (rs1)
    input  wire [31:0] b,          // divisor  (rs2)
    input  wire [2:0]  op,         // MD_DIV / MD_DIVU / MD_REM / MD_REMU
    output reg  [31:0] result,
    output reg          busy,
    output reg          done
);
    reg        signed_op;
    reg        want_rem;
    reg  [31:0] a_mag, b_mag;
    reg        result_neg, rem_neg;
    reg  [63:0] work;      // {remainder[31:0], quotient[31:0]}
    reg  [31:0] divisor_r;
    reg  [5:0]  count;
    reg        use_iterative; // 0 = div-by-zero/overflow shortcut, 1 = real divide

    wire is_div_zero = (b == 32'h0);
    wire is_overflow = signed_op && (a == 32'h8000_0000) && (b == 32'hFFFF_FFFF);

    localparam S_IDLE = 2'b00, S_RUN = 2'b01, S_DONE = 2'b10;
    reg [1:0] state;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state   <= S_IDLE;
            busy    <= 1'b0;
            done    <= 1'b0;
            result  <= 32'h0;
        end else begin
            done <= 1'b0;
            case (state)
                S_IDLE: begin
                    if (start) begin
                        signed_op = (op == `MD_DIV) || (op == `MD_REM);
                        want_rem  = (op == `MD_REM) || (op == `MD_REMU);

                        if (is_div_zero) begin
                            result        <= want_rem ? a : 32'hFFFF_FFFF;
                            use_iterative <= 1'b0;
                            busy          <= 1'b1;
                            state         <= S_DONE;
                        end else if (signed_op && (a == 32'h8000_0000) && (b == 32'hFFFF_FFFF)) begin
                            result        <= want_rem ? 32'h0 : 32'h8000_0000;
                            use_iterative <= 1'b0;
                            busy          <= 1'b1;
                            state         <= S_DONE;
                        end else begin
                            a_mag      = (signed_op && a[31]) ? (~a + 1'b1) : a;
                            b_mag      = (signed_op && b[31]) ? (~b + 1'b1) : b;
                            result_neg = signed_op && (a[31] ^ b[31]);
                            rem_neg    = signed_op && a[31];
                            work       <= {32'h0, a_mag};
                            divisor_r  <= b_mag;
                            count      <= 6'd0;
                            use_iterative <= 1'b1;
                            busy       <= 1'b1;
                            state      <= S_RUN;
                        end
                    end
                end

                S_RUN: begin
                    begin : divide_step
                        reg [32:0] rem_shift;
                        reg [63:0] work_shifted;
                        work_shifted = work << 1;
                        rem_shift = {1'b0, work_shifted[63:32]} - {1'b0, divisor_r};
                        if (!rem_shift[32])
                            work <= {rem_shift[31:0], work_shifted[31:1], 1'b1};
                        else
                            work <= work_shifted;
                    end
                    if (count == 6'd31)
                        state <= S_DONE;
                    count <= count + 1'b1;
                end

                S_DONE: begin
                    if (use_iterative) begin
                        if (want_rem)
                            result <= rem_neg ? (~work[63:32] + 1'b1) : work[63:32];
                        else
                            result <= result_neg ? (~work[31:0] + 1'b1) : work[31:0];
                    end
                    // else: result already set by the shortcut path in S_IDLE
                    busy  <= 1'b0;
                    done  <= 1'b1;
                    state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule
