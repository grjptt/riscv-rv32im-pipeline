// =============================================================
// hazard_unit.v -- stall / flush control for the whole pipeline
// Handles three hazard classes:
//  1. Load-use: instr in EX is a load, and ID needs that dest reg
//     -> stall PC/IF-ID for 1 cycle, bubble ID/EX.
//  2. Divide-busy: EX-stage div/rem not finished
//     -> stall PC/IF-ID/ID-EX, bubble EX/MEM, every cycle it's busy.
//  3. Control hazard: branch/jump resolved taken in EX
//     -> flush IF/ID and ID/EX (2-cycle penalty).
// =============================================================
module hazard_unit (
    input  wire        id_ex_mem_read,     // load in EX (load-use check)
    input  wire [4:0]  id_ex_rd,
    input  wire [4:0]  if_id_rs1,
    input  wire [4:0]  if_id_rs2,

    input  wire         muldiv_busy,        // divider stalling EX

    input  wire         branch_taken,       // resolved in EX

    output wire         pc_write,
    output wire         if_id_stall,
    output wire         if_id_flush,
    output wire         id_ex_stall,
    output wire         id_ex_flush,
    output wire         ex_mem_flush
);
    wire load_use_hazard = id_ex_mem_read && (id_ex_rd != 5'd0) &&
                            ((id_ex_rd == if_id_rs1) || (id_ex_rd == if_id_rs2));

    wire stall_pipeline = load_use_hazard || muldiv_busy;

    assign pc_write    = !stall_pipeline;
    assign if_id_stall = stall_pipeline;
    // a taken branch/jump must flush IF/ID even though nothing is stalling
    assign if_id_flush = branch_taken;

    assign id_ex_stall = muldiv_busy;                 // freeze EX during divide
    assign id_ex_flush = load_use_hazard || branch_taken; // bubble in on load-use or squash

    assign ex_mem_flush = muldiv_busy;                // bubble MEM while dividing
endmodule
