// ============================================================
// Testbench: tb_mbist_controller
// DUT: mbist_controller
// Simulator: Synopsys VCS
// Checks: reset behavior, RESET->TEST transition on start,
//         TEST->RESET transition on cout, output correctness
//         in each state, rst priority over start/cout
// ============================================================

module tb_mbist_controller;

    // ---- DUT signals ----
    logic clk, rst, start, cout;
    logic NbarT, ld;

    // ---- Instantiate DUT ----
    mbist_controller dut (
        .clk   (clk),
        .rst   (rst),
        .start (start),
        .cout  (cout),
        .NbarT (NbarT),
        .ld    (ld)
    );

    // ---- Clock: 10ns period ----
    initial clk = 0;
    always #5 clk = ~clk;

    // ---- Task: check outputs one cycle after posedge ----
    task automatic check(
        input exp_NbarT, exp_ld,
        input [63:0] test_num
    );
        @(posedge clk); #1;
        if (NbarT !== exp_NbarT || ld !== exp_ld) begin
            $display("FAIL test %0d: got NbarT=%b ld=%b | exp NbarT=%b ld=%b",
                     test_num, NbarT, ld, exp_NbarT, exp_ld);
            $display("@@@FAIL");
            $finish;
        end
    endtask

    initial begin
        $display("---- Controller Testbench ----");

        // ---- Init all inputs ----
        rst = 1; start = 0; cout = 0;

        // ---- 1. Reset — FSM should be in RESET_STATE ----
        //    NbarT=0, ld=1
        check(1'b0, 1'b1, 1);
        check(1'b0, 1'b1, 2); // stays in RESET without start

        // ---- 2. Deassert rst, start=0 — should stay in RESET ----
        @(negedge clk);
        rst = 0; start = 0;
        check(1'b0, 1'b1, 3);
        check(1'b0, 1'b1, 4);

        // ---- 3. Assert start — should move to TEST ----
        //    NbarT=1, ld=0
        @(negedge clk);
        start = 1;
        check(1'b1, 1'b0, 5);

        // ---- 4. Deassert start — stays in TEST (cout still 0) ----
        @(negedge clk);
        start = 0;
        check(1'b1, 1'b0, 6);
        check(1'b1, 1'b0, 7);

        // ---- 5. Assert cout — should move back to RESET ----
        //    NbarT=0, ld=1
        @(negedge clk);
        cout = 1;
        check(1'b0, 1'b1, 8);

        // ---- 6. Deassert cout — stays in RESET (start=0) ----
        @(negedge clk);
        cout = 0;
        check(1'b0, 1'b1, 9);
        check(1'b0, 1'b1, 10);

        // ---- 7. Start again → TEST, then rst overrides → back to RESET ----
        @(negedge clk);
        start = 1;
        check(1'b1, 1'b0, 11); // now in TEST
        @(negedge clk);
        start = 0;
        rst   = 1;             // assert rst while in TEST
        check(1'b0, 1'b1, 12); // rst forces RESET_STATE

        // ---- 8. rst stays high — stays in RESET regardless of start ----
        @(negedge clk);
        start = 1; // start asserted but rst also high
        check(1'b0, 1'b1, 13); // rst takes priority

        // ---- 9. Release rst — now start is high, should go to TEST ----
        @(negedge clk);
        rst = 0; // start still high
        check(1'b1, 1'b0, 14);

        // ---- 10. Full cycle: TEST -> cout -> RESET -> start -> TEST ----
        @(negedge clk);
        start = 0; cout = 1;
        check(1'b0, 1'b1, 15); // back to RESET
        @(negedge clk);
        cout = 0; start = 1;
        check(1'b1, 1'b0, 16); // back to TEST
        @(negedge clk);
        start = 0; cout = 1;
        check(1'b0, 1'b1, 17); // back to RESET

        // ---- 11. Verify NbarT and ld are always complementary ----
        @(negedge clk);
        cout = 0; start = 0; rst = 1;
        @(posedge clk); #1;
        if (NbarT === ld) begin
            $display("FAIL test 18: NbarT and ld must always be complementary, got NbarT=%b ld=%b",
                     NbarT, ld);
            $display("@@@FAIL");
            $finish;
        end
        @(negedge clk);
        rst = 0; start = 1;
        @(posedge clk); #1;
        if (NbarT === ld) begin
            $display("FAIL test 19: NbarT and ld must always be complementary, got NbarT=%b ld=%b",
                     NbarT, ld);
            $display("@@@FAIL");
            $finish;
        end

        $display("All mbist_controller tests passed.");
        $display("@@@PASS");
        $finish;
    end

endmodule
