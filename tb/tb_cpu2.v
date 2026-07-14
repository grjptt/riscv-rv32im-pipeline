`timescale 1ns/1ps
module tb_cpu2;
    reg clk = 0;
    reg rst_n = 0;
    always #5 clk = ~clk;

    cpu_top #(
        .IMEM_INIT("sw/test2.hex"),
        .IMEM_WORDS(4096),
        .DMEM_BYTES(4096)
    ) dut ( .clk(clk), .rst_n(rst_n) );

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
        repeat (150) @(posedge clk);

        $display("---------------------------------------------");
        check(dut.u_rf.regs[1],  32'hFFFF_FFEC, "x1  (-20)");
        check(dut.u_rf.regs[2],  32'd3,          "x2  (3)");
        check(dut.u_rf.regs[3],  32'hFFFF_FFFA,  "x3  (div -20/3 = -6)");
        check(dut.u_rf.regs[4],  32'hFFFF_FFFE,  "x4  (rem -20%3 = -2)");
        check(dut.u_rf.regs[5],  32'h5555_554E,  "x5  (divu bit-pattern)");
        check(dut.u_rf.regs[6],  32'd9,           "x6  (mul right after divide)");
        check(dut.u_rf.regs[7],  32'hFFFF_FFF8,  "x7  (chained fwd through div results)");
        check(dut.u_rf.regs[9],  32'd55,          "x9  (bne taken lands here)");
        check(dut.u_rf.regs[8],  32'd0,           "x8  (bne must skip this)");
        check(dut.u_rf.regs[10], 32'd66,          "x10 (beq NOT taken, falls through)");
        check(dut.u_rf.regs[11], 32'd400,         "x11 (mul (-20)*(-20)=400)");
        check(dut.u_rf.regs[12], 32'd0,           "x12 (mulh of 400 = 0)");

        $display("---------------------------------------------");
        if (errors == 0) $display("ALL TESTS PASSED (test2)");
        else $display("%0d TEST(S) FAILED (test2)", errors);
        $finish;
    end

    initial begin
        #5000;
        $display("TIMEOUT");
        $finish;
    end
endmodule
