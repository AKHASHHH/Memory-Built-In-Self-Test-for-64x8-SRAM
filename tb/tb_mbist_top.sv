// ============================================================
// Testbench: tb_mbist_top
// DUT: mbist_top (top module)
// Simulator: Synopsys VCS
// Tests: Normal mode write/read, BIST mode full run,
//        fail detection
// ============================================================

module tb_mbist_top;

    localparam SIZE   = 6;
    localparam LENGTH = 8;

    logic              clk, rst, start;
    logic              csin, rwbarin, opr;
    logic [SIZE-1:0]   address;
    logic [LENGTH-1:0] datain;
    logic [LENGTH-1:0] dataout;
    logic              fail;

    mbist_top #(.size(SIZE), .length(LENGTH)) dut (
        .clk     (clk),
        .rst     (rst),
        .start   (start),
        .csin    (csin),
        .rwbarin (rwbarin),
        .opr     (opr),
        .address (address),
        .datain  (datain),
        .dataout (dataout),
        .fail    (fail)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // ---- Task: normal mode write ----
    task automatic normal_write(
        input [SIZE-1:0]   addr,
        input [LENGTH-1:0] data
    );
        @(negedge clk);
        csin    = 1'b1;
        rwbarin = 1'b0;
        address = addr;
        datain  = data;
        @(posedge clk); #1;
    endtask

    // ---- Task: normal mode read and check ----
    task automatic normal_read_check(
        input [SIZE-1:0]   addr,
        input [LENGTH-1:0] exp_data,
        input [63:0]       test_num
    );
        @(negedge clk);
        csin    = 1'b1;
        rwbarin = 1'b1;
        address = addr;
        @(posedge clk); #1;
        #1;
        if (dataout !== exp_data) begin
            $display("FAIL test %0d: normal read addr=%0d | got=%0h | exp=%0h",
                     test_num, addr, dataout, exp_data);
            $display("@@@FAIL");
            $finish;
        end
    endtask

    integer i;
    integer bist_cycles;

    initial begin
        $display("---- BIST Top Module Testbench ----");

        // ---- Initialize ----
        rst     = 1;
        start   = 0;
        csin    = 0;
        rwbarin = 0;
        opr     = 0;
        address = 0;
        datain  = 0;

        // ---- 1. Reset the system ----
        @(posedge clk); #1;
        @(posedge clk); #1;
        @(negedge clk);
        rst = 0;

        // ---- 2. Normal mode: write and read back ----
        normal_write(6'd0, 8'hAB);
        normal_read_check(6'd0, 8'hAB, 1);

        normal_write(6'd1, 8'hCD);
        normal_read_check(6'd1, 8'hCD, 2);

        normal_write(6'd63, 8'hEF);
        normal_read_check(6'd63, 8'hEF, 3);

        // ---- 3. cs=0 in normal mode should not write ----
        @(negedge clk);
        csin    = 1'b0;
        rwbarin = 1'b0;
        address = 6'd0;
        datain  = 8'hFF;
        @(posedge clk); #1;
        // read back - should still be 0xAB
        normal_read_check(6'd0, 8'hAB, 4);

        // ---- 4. BIST mode: start test, let it run to completion ----
        // Reset first
        @(negedge clk);
        rst = 1;
        csin = 0; rwbarin = 0; opr = 0;
        @(posedge clk); #1;
        @(posedge clk); #1;
        @(negedge clk);
        rst = 0;

        // Start BIST
        @(negedge clk);
        start = 1;
        opr   = 1;
        @(posedge clk); #1; // mbist_controller transitions to TEST_STATE
        @(negedge clk);
        start = 0; // deassert start after one cycle

        // Wait for BIST to complete (mbist_counter wraps around 1024 cycles)
        // The mbist_counter counts from 0 to 1023 then cout=1 returns to RESET
        bist_cycles = 0;
        while (dut.NbarT === 1'b1 && bist_cycles < 1200) begin
            @(posedge clk); #1;
            bist_cycles = bist_cycles + 1;
        end

        if (bist_cycles >= 1200) begin
            $display("FAIL test 5: BIST did not complete within 1200 cycles");
            $display("@@@FAIL");
            $finish;
        end

        $display("BIST completed in %0d cycles", bist_cycles);

        // ---- 5. After BIST, fail should be 0 for a working memory ----
        // (SRAM has no faults, so BIST should pass)
        // Check that we are back in RESET state
        @(posedge clk); #1;
        if (dut.NbarT !== 1'b0) begin
            $display("FAIL test 6: after BIST, NbarT should be 0 (RESET), got %b", dut.NbarT);
            $display("@@@FAIL");
            $finish;
        end

        // ---- 6. Verify fail was not asserted during a correct BIST ----
        // Run BIST again and monitor fail throughout
        @(negedge clk);
        rst = 1;
        @(posedge clk); #1;
        @(posedge clk); #1;
        @(negedge clk);
        rst = 0;

        @(negedge clk);
        start = 1;
        opr   = 1;
        @(posedge clk); #1;
        @(negedge clk);
        start = 0;

        bist_cycles = 0;
        while (dut.NbarT === 1'b1 && bist_cycles < 1200) begin
            @(posedge clk); #1;
            if (fail === 1'b1) begin
                $display("FAIL test 7: fail asserted during correct BIST at cycle %0d", bist_cycles);
                $display("@@@FAIL");
                $finish;
            end
            bist_cycles = bist_cycles + 1;
        end

        // ---- 7. opr=0 should suppress fail ----
        @(negedge clk);
        rst = 1;
        @(posedge clk); #1;
        @(negedge clk);
        rst = 0;
        opr = 0;

        @(negedge clk);
        start = 1;
        @(posedge clk); #1;
        @(negedge clk);
        start = 0;

        // Run a few BIST cycles with opr=0
        for (i = 0; i < 20; i = i + 1) begin
            @(posedge clk); #1;
            if (fail === 1'b1) begin
                $display("FAIL test 8: fail asserted with opr=0 at cycle %0d", i);
                $display("@@@FAIL");
                $finish;
            end
        end

        // ---- 8. Normal mode after BIST - verify memory is accessible ----
        // Reset to exit BIST
        @(negedge clk);
        rst = 1;
        opr = 0;
        @(posedge clk); #1;
        @(posedge clk); #1;
        @(negedge clk);
        rst = 0;

        // Write and read in normal mode
        normal_write(6'd10, 8'h42);
        normal_read_check(6'd10, 8'h42, 9);

        $display("All BIST tests passed.");
        $display("@@@PASS");
        $finish;
    end

endmodule
