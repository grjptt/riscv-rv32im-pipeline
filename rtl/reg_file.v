// =============================================================
// reg_file.v -- 32 x 32-bit register file
// Two async read ports, one synchronous write port, x0 = 0.
// Write-then-read same cycle is forwarded internally so a WB
// happening this cycle is visible to a decode reading this cycle.
// =============================================================
module reg_file (
    input  wire        clk,
    input  wire         rst_n,

    input  wire [4:0]  rs1_addr,
    input  wire [4:0]  rs2_addr,
    output wire [31:0] rs1_data,
    output wire [31:0] rs2_data,

    input  wire         we,
    input  wire [4:0]   rd_addr,
    input  wire [31:0]  rd_data
);
    reg [31:0] regs [1:31];
    integer i;

    initial begin
        for (i = 1; i <= 31; i = i + 1)
            regs[i] = 32'h0;
    end

    always @(posedge clk) begin
        if (we && rd_addr != 5'd0)
            regs[rd_addr] <= rd_data;
    end

    assign rs1_data = (rs1_addr == 5'd0) ? 32'h0 :
                       (we && rd_addr == rs1_addr && rd_addr != 5'd0) ? rd_data :
                       regs[rs1_addr];

    assign rs2_data = (rs2_addr == 5'd0) ? 32'h0 :
                       (we && rd_addr == rs2_addr && rd_addr != 5'd0) ? rd_data :
                       regs[rs2_addr];
endmodule
