// =============================================================
// instr_mem.v -- Instruction Memory
// Standing in for the AXI instruction master + external memory
// in the project plan's Phase 5. Word-addressable, combinational
// read (single cycle fetch, no wait states).
// =============================================================
module instr_mem #(
    parameter MEM_WORDS = 4096,
    parameter INIT_FILE = ""
) (
    input  wire [31:0] addr,     // byte address
    output wire [31:0] instr
);
    reg [31:0] mem [0:MEM_WORDS-1];
    integer i;

    initial begin
        for (i = 0; i < MEM_WORDS; i = i + 1)
            mem[i] = 32'h0000_0013; // NOP (addi x0,x0,0) fill
        if (INIT_FILE != "")
            $readmemh(INIT_FILE, mem);
    end

    assign instr = mem[addr[31:2]];
endmodule
