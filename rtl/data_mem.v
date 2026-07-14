// =============================================================
// data_mem.v -- Data Memory (stand-in for AXI data master + RAM)
// Byte-addressable via a byte-array model; supports LB/LH/LW/
// LBU/LHU and SB/SH/SW with correct sign/zero extension.
// =============================================================
module data_mem #(
    parameter MEM_BYTES = 16384
) (
    input  wire        clk,
    input  wire [31:0] addr,
    input  wire         mem_read,
    input  wire         mem_write,
    input  wire [2:0]  funct3,     // load/store width + signedness
    input  wire [31:0] write_data,
    output reg  [31:0] read_data
);
    reg [7:0] mem [0:MEM_BYTES-1];
    integer i;
    initial begin
        for (i = 0; i < MEM_BYTES; i = i + 1)
            mem[i] = 8'h0;
    end

    wire [31:0] w = addr[31:0];

    // ---- store ----
    always @(posedge clk) begin
        if (mem_write) begin
            case (funct3)
                3'b000: begin // SB
                    mem[w] <= write_data[7:0];
                end
                3'b001: begin // SH
                    mem[w]   <= write_data[7:0];
                    mem[w+1] <= write_data[15:8];
                end
                3'b010: begin // SW
                    mem[w]   <= write_data[7:0];
                    mem[w+1] <= write_data[15:8];
                    mem[w+2] <= write_data[23:16];
                    mem[w+3] <= write_data[31:24];
                end
                default: ; // illegal store width, ignored
            endcase
        end
    end

    // ---- load (combinational read, sign/zero extend) ----
    always @(*) begin
        case (funct3)
            3'b000: read_data = {{24{mem[w][7]}}, mem[w]};                       // LB
            3'b001: read_data = {{16{mem[w+1][7]}}, mem[w+1], mem[w]};           // LH
            3'b010: read_data = {mem[w+3], mem[w+2], mem[w+1], mem[w]};          // LW
            3'b100: read_data = {24'h0, mem[w]};                                 // LBU
            3'b101: read_data = {16'h0, mem[w+1], mem[w]};                       // LHU
            default: read_data = 32'h0;
        endcase
    end
endmodule
