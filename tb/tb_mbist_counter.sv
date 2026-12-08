// ============================================================
// Testbench: tb_mbist_counter
// DUT: mbist_counter (length=10, default)
// Simulator: Synopsys VCS
// ============================================================

module tb_mbist_counter;

    localparam LENGTH = 10;

    logic              clk;
    logic              cen;
    logic              ld;
    logic              u_d;
    logic [LENGTH-1:0] d_in;
    logic [LENGTH-1:0] q;
    logic              cout;

    mbist_counter #(.length(LENGTH)) dut (
        .clk  (clk),
        .cen  (cen),
        .ld   (ld),
        .u_d  (u_d),
        .d_in (d_in),
        .q    (q),
        .cout (cout)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check_q(
        input [LENGTH-1:0] exp_q,
        input [63:0]       test_num
    );
        @(posedge clk); #1;
        if (q !== exp_q) begin
            $display("FAIL test %0d: got q=%0d | exp q=%0d", test_num, q, exp_q);
            $display("@@@FAIL");
            $finish;
        end
    endtask

    integer i;

    initial begin
        $display("---- Counter Testbench ----");

        cen = 0; ld = 0; u_d = 1; d_in = 0;

        // 1. Load value 5
        @(negedge clk);
        cen = 1; ld = 1; d_in = 10'd5;
        check_q(10'd5, 1);

        // 2. Count up from 5
        ld = 0; u_d = 1;
        check_q(10'd6,  2);
        check_q(10'd7,  3);
        check_q(10'd8,  4);
        check_q(10'd9,  5);
        check_q(10'd10, 6);

        // 3. Count down
        u_d = 0;
        check_q(10'd9, 7);
        check_q(10'd8, 8);
        check_q(10'd7, 9);

        // 4. cen=0 hold
        @(negedge clk);
        cen = 0;
        @(posedge clk); #1;
        if (q !== 10'd7) begin
            $display("FAIL test 10: cen=0 should hold q, got q=%0d", q);
            $display("@@@FAIL");
            $finish;
        end

        // 5. Re-enable count down
        @(negedge clk);
        cen = 1; u_d = 0;
        check_q(10'd6, 11);
        check_q(10'd5, 12);

        // 6. Load mid-count
        @(negedge clk);
        ld = 1; d_in = 10'd1020;
        check_q(10'd1020, 13);

        // 7. Count up through wrap
        ld = 0; u_d = 1;
        check_q(10'd1021, 14);
        check_q(10'd1022, 15);
        check_q(10'd1023, 16);
        check_q(10'd0,    17);
        // ---- cout MUST be 1 on up overflow (1023 -> 0) ----
        if (cout !== 1'b1) begin
            $display("FAIL test 17b: cout must be 1 on up overflow (1023->0), got cout=%b", cout);
            $display("@@@FAIL");
            $finish;
        end

        // 8. Continue up
        check_q(10'd1, 18);
        check_q(10'd2, 19);

        // 9. Load 2, count down through underflow
        @(negedge clk);
        ld = 1; d_in = 10'd2;
        check_q(10'd2, 20);
        ld = 0; u_d = 0;
        check_q(10'd1,    21);
        check_q(10'd0,    22);
        check_q(10'd1023, 23);
        // ---- cout MUST be 1 on down underflow (0 -> 1023) ----
        if (cout !== 1'b1) begin
            $display("FAIL test 23b: cout must be 1 on down underflow (0->1023), got cout=%b", cout);
            $display("@@@FAIL");
            $finish;
        end

        // 10. Continue down
        check_q(10'd1022, 24);

        // 11. Load zero
        @(negedge clk);
        ld = 1; d_in = 10'd0;
        check_q(10'd0, 25);

        // 12. Load max
        @(negedge clk);
        d_in = 10'd1023;
        check_q(10'd1023, 26);

        // 13. ld priority over u_d=1 - both high, ld must win
        @(negedge clk);
        ld = 1; u_d = 1; d_in = 10'd50;
        check_q(10'd50, 27);

        // 14. ld priority over u_d=0 - both high, ld must win
        @(negedge clk);
        ld = 1; u_d = 0; d_in = 10'd100;
        check_q(10'd100, 28);

        // 15. cen=0 with ld=1 - should NOT load
        @(negedge clk);
        cen = 0; ld = 1; d_in = 10'd999;
        @(posedge clk); #1;
        if (q !== 10'd100) begin
            $display("FAIL test 29: cen=0 ld=1 should hold q=100, got q=%0d", q);
            $display("@@@FAIL");
            $finish;
        end

        // 16. cen=0 with u_d=1 - should NOT count
        @(negedge clk);
        ld = 0; u_d = 1;
        @(posedge clk); #1;
        if (q !== 10'd100) begin
            $display("FAIL test 30: cen=0 u_d=1 should hold q=100, got q=%0d", q);
            $display("@@@FAIL");
            $finish;
        end

        // 17. Second up overflow run from a different start point
        @(negedge clk);
        cen = 1; ld = 1; d_in = 10'd1022;
        check_q(10'd1022, 31);
        ld = 0; u_d = 1;
        check_q(10'd1023, 32);
        check_q(10'd0,    33);
        if (cout !== 1'b1) begin
            $display("FAIL test 33b: cout must be 1 on up overflow (run 2), got cout=%b", cout);
            $display("@@@FAIL");
            $finish;
        end

        // 18. Second down underflow run from a different start point
        @(negedge clk);
        ld = 1; d_in = 10'd1;
        check_q(10'd1, 34);
        ld = 0; u_d = 0;
        check_q(10'd0,    35);
        check_q(10'd1023, 36);
        if (cout !== 1'b1) begin
            $display("FAIL test 36b: cout must be 1 on down underflow (run 2), got cout=%b", cout);
            $display("@@@FAIL");
            $finish;
        end

        $display("All mbist_counter tests passed.");
        $display("@@@PASS");
        $finish;
    end

endmodule
