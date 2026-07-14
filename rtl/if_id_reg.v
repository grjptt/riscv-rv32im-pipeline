// =============================================================
// if_id_reg.v -- IF/ID pipeline register
// =============================================================
module if_id_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        stall,     // hold current contents (load-use hazard)
    input  wire        flush,     // insert bubble (branch/jump taken)

    input  wire [31:0] instr_in,
    input  wire [31:0] pc_in,
    input  wire [31:0] pc_plus4_in,

    output reg  [31:0] instr_out,
    output reg  [31:0] pc_out,
    output reg  [31:0] pc_plus4_out
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            instr_out    <= 32'h0000_0013; // NOP
            pc_out       <= 32'h0;
            pc_plus4_out <= 32'h0;
        end else if (flush) begin
            instr_out    <= 32'h0000_0013; // NOP
            pc_out       <= 32'h0;
            pc_plus4_out <= 32'h0;
        end else if (!stall) begin
            instr_out    <= instr_in;
            pc_out       <= pc_in;
            pc_plus4_out <= pc_plus4_in;
        end
        // else hold (stall)
    end
endmodule
