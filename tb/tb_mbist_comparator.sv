// ============================================================
// Testbench: tb_mbist_comparator
// DUT: mbist_comparator
// Simulator: Synopsys VCS
// Checks: gt, eq, lt for all comparison cases
// ============================================================


module tb_mbist_comparator;

    // ---- DUT signals ----
    logic [7:0] data_t;
    logic [7:0] ramout;
    logic       gt, eq, lt;

    // ---- Instantiate DUT ----
    mbist_comparator dut (
        .data_t (data_t),
        .ramout (ramout),
        .gt     (gt),
        .eq     (eq),
        .lt     (lt)
    );

    // ---- Task: check one vector ----
    task automatic check(
        input [7:0] a, b,
        input exp_gt, exp_eq, exp_lt,
        input [63:0] test_num
    );
        data_t = a;
        ramout = b;
        #5; // allow combinational settle
        if (gt !== exp_gt || eq !== exp_eq || lt !== exp_lt) begin
            $display("FAIL: test %0d | data_t=%0d ramout=%0d | got gt=%b eq=%b lt=%b | exp gt=%b eq=%b lt=%b",
                     test_num, a, b, gt, eq, lt, exp_gt, exp_eq, exp_lt);
            $display("@@@FAIL");
            $finish;
        end
    endtask

    integer i;

    initial begin
        $display("---- Comparator Testbench ----");

        // ---- 1. Equal ----
        check(8'd0,   8'd0,   0, 1, 0, 1);
        check(8'd128, 8'd128, 0, 1, 0, 2);
        check(8'd255, 8'd255, 0, 1, 0, 3);

        // ---- 2. Greater than ----
        check(8'd1,   8'd0,   1, 0, 0, 4);
        check(8'd200, 8'd100, 1, 0, 0, 5);
        check(8'd255, 8'd254, 1, 0, 0, 6);

        // ---- 3. Less than ----
        check(8'd0,   8'd1,   0, 0, 1, 7);
        check(8'd100, 8'd200, 0, 0, 1, 8);
        check(8'd254, 8'd255, 0, 0, 1, 9);

        // ---- 4. Boundary sweep ----
        check(8'd0,   8'd255, 0, 0, 1, 10);
        check(8'd255, 8'd0,   1, 0, 0, 11);

        // ---- 5. Exhaustive spot check — walk through 0..255 vs fixed ----
        for (i = 0; i < 256; i = i + 1) begin
            data_t = i[7:0];
            ramout = 8'd127;
            #5;
            if (i < 127) begin
                if (gt !== 0 || eq !== 0 || lt !== 1) begin
                    $display("@@@FAIL");
                    $finish;
                end
            end else if (i == 127) begin
                if (gt !== 0 || eq !== 1 || lt !== 0) begin
                    $display("@@@FAIL");
                    $finish;
                end
            end else begin
                if (gt !== 1 || eq !== 0 || lt !== 0) begin
                    $display("@@@FAIL");
                    $finish;
                end
            end
        end

        // ---- 6. Mutual exclusivity check: exactly one flag high ----
        for (i = 0; i < 256; i = i + 16) begin
            data_t = i[7:0];
            ramout = 8'd80;
            #5;
            if ({gt,eq,lt} !== 3'b100 && {gt,eq,lt} !== 3'b010 && {gt,eq,lt} !== 3'b001) begin
                $display("FAIL: mutual exclusivity violated at data_t=%0d ramout=80", i);
                $display("@@@FAIL");
                $finish;
            end
        end

        $display("All mbist_comparator tests passed.");
        $display("@@@PASS");
        $finish;
    end

endmodule
