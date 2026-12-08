// ============================================================
// Testbench: tb_mbist_mux
// DUT: mbist_mux (parameterized WIDTH)
// Simulator: Synopsys VCS
// Tests: NbarT selection for WIDTH=8 and WIDTH=6
// ============================================================

module tb_mbist_mux;

    // ---- WIDTH=8 instance signals ----
    logic [7:0] normal_in_8, bist_in_8, out_8;
    logic       NbarT_8;

    mbist_mux #(.WIDTH(8)) dut_8 (
        .normal_in (normal_in_8),
        .bist_in   (bist_in_8),
        .NbarT     (NbarT_8),
        .out       (out_8)
    );

    // ---- WIDTH=6 instance signals ----
    logic [5:0] normal_in_6, bist_in_6, out_6;
    logic       NbarT_6;

    mbist_mux #(.WIDTH(6)) dut_6 (
        .normal_in (normal_in_6),
        .bist_in   (bist_in_6),
        .NbarT     (NbarT_6),
        .out       (out_6)
    );

    // ---- Task: check WIDTH=8 mux ----
    task automatic check_8(
        input [7:0] n_in, b_in,
        input       sel,
        input [7:0] exp_out,
        input [63:0] test_num
    );
        normal_in_8 = n_in;
        bist_in_8   = b_in;
        NbarT_8     = sel;
        #5;
        if (out_8 !== exp_out) begin
            $display("FAIL test %0d (W=8): normal=%0h mbist_top=%0h NbarT=%b | got=%0h exp=%0h",
                     test_num, n_in, b_in, sel, out_8, exp_out);
            $display("@@@FAIL");
            $finish;
        end
    endtask

    // ---- Task: check WIDTH=6 mux ----
    task automatic check_6(
        input [5:0] n_in, b_in,
        input       sel,
        input [5:0] exp_out,
        input [63:0] test_num
    );
        normal_in_6 = n_in;
        bist_in_6   = b_in;
        NbarT_6     = sel;
        #5;
        if (out_6 !== exp_out) begin
            $display("FAIL test %0d (W=6): normal=%0h mbist_top=%0h NbarT=%b | got=%0h exp=%0h",
                     test_num, n_in, b_in, sel, out_6, exp_out);
            $display("@@@FAIL");
            $finish;
        end
    endtask

    initial begin
        $display("---- Multiplexer Testbench ----");

        // ---- WIDTH=8 tests ----

        // 1. NbarT=0 selects normal_in
        check_8(8'hAA, 8'h55, 1'b0, 8'hAA, 1);

        // 2. NbarT=1 selects bist_in
        check_8(8'hAA, 8'h55, 1'b1, 8'h55, 2);

        // 3. Both inputs zero, NbarT=0
        check_8(8'h00, 8'hFF, 1'b0, 8'h00, 3);

        // 4. Both inputs zero, NbarT=1
        check_8(8'h00, 8'hFF, 1'b1, 8'hFF, 4);

        // 5. Both inputs same value
        check_8(8'hCC, 8'hCC, 1'b0, 8'hCC, 5);
        check_8(8'hCC, 8'hCC, 1'b1, 8'hCC, 6);

        // 6. All ones and all zeros
        check_8(8'hFF, 8'h00, 1'b0, 8'hFF, 7);
        check_8(8'hFF, 8'h00, 1'b1, 8'h00, 8);

        // 7. Toggle NbarT - verify output changes
        check_8(8'h12, 8'h34, 1'b0, 8'h12, 9);
        check_8(8'h12, 8'h34, 1'b1, 8'h34, 10);

        // ---- WIDTH=6 tests ----

        // 8. NbarT=0 selects normal_in
        check_6(6'h3F, 6'h00, 1'b0, 6'h3F, 11);

        // 9. NbarT=1 selects bist_in
        check_6(6'h3F, 6'h00, 1'b1, 6'h00, 12);

        // 10. Various address patterns
        check_6(6'h15, 6'h2A, 1'b0, 6'h15, 13);
        check_6(6'h15, 6'h2A, 1'b1, 6'h2A, 14);

        // 11. Boundary values
        check_6(6'h00, 6'h3F, 1'b0, 6'h00, 15);
        check_6(6'h00, 6'h3F, 1'b1, 6'h3F, 16);

        // 12. Same value both inputs
        check_6(6'h1E, 6'h1E, 1'b0, 6'h1E, 17);
        check_6(6'h1E, 6'h1E, 1'b1, 6'h1E, 18);

        $display("All mbist_mux tests passed.");
        $display("@@@PASS");
        $finish;
    end

endmodule
