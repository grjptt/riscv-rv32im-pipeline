`timescale 1ns/1ps
module tb_cpu;
    reg clk = 0;
    reg rst_n = 0;

    always #5 clk = ~clk;

    cpu_top #(
        .IMEM_INIT("sw/test.hex"),
        .IMEM_WORDS(4096),
        .DMEM_BYTES(4096)
    ) dut (
        .clk   (clk),
        .rst_n (rst_n)
    );

    integer errors = 0;
    task check(input [31:0] got, input [31:0] exp, input [127:0] name);
        begin
            if (got !== exp) begin
                errors = errors + 1;
                $display("FAIL %0s : expected 0x%08x got 0x%08x", name, exp, got);
            end else begin
                $display("PASS %0s : 0x%08x", name, got);
            end
        end
    endtask

    initial begin
        rst_n = 0;
        repeat (3) @(posedge clk);
        rst_n = 1;

        // enough cycles: ~32 instr + 33-cycle divide x2 + stalls + margin
        repeat (250) @(posedge clk);

        $display("---------------------------------------------");
        check(dut.u_rf.regs[1],  32'd5,   "x1  (addi)");
        check(dut.u_rf.regs[2],  32'd7,   "x2  (addi)");
        check(dut.u_rf.regs[3],  32'd12,  "x3  (add, EX/MEM fwd)");
        check(dut.u_rf.regs[4],  32'd7,   "x4  (sub, EX/MEM fwd)");
        check(dut.u_rf.regs[5],  32'd19,  "x5  (add, MEM/WB fwd)");
        check(dut.u_rf.regs[6],  32'd35,  "x6  (mul)");
        check(dut.u_rf.regs[7],  32'd0,   "x7  (mulh sanity)");
        check(dut.u_rf.regs[8],  32'd1,   "x8  (div)");
        check(dut.u_rf.regs[9],  32'd2,   "x9  (rem)");
        check(dut.u_rf.regs[10], 32'd3,   "x10 (add after div, fwd)");
        check(dut.u_rf.regs[11], 32'd35,  "x11 (lw)");
        check(dut.u_rf.regs[12], 32'd70,  "x12 (add, load-use stall)");
        check(dut.u_rf.regs[13], 32'd100, "x13 (branch not-skipped path)");
        check(dut.u_rf.regs[14], 32'd42,  "x14 (branch target reached)");
        check(dut.u_rf.regs[15], 32'd72,  "x15 (jal link = pc+4)");
        check(dut.u_rf.regs[16], 32'd0,   "x16 (jal must skip this)");
        check(dut.u_rf.regs[17], 32'd77,  "x17 (jal target reached)");
        check(dut.u_rf.regs[18], 32'hFFFF_FFFF, "x18 (divu by zero)");
        check(dut.u_rf.regs[19], 32'd7,   "x19 (remu by zero = dividend)");
        check(dut.u_rf.regs[20], 32'h0000_1000, "x20 (lui)");
        check(dut.u_rf.regs[21], 32'h0000_105C, "x21 (auipc, pc=0x5C)");

        $display("---------------------------------------------");
        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

    // safety timeout
    initial begin
        #10000;
        $display("TIMEOUT");
        $finish;
    end
endmodule
