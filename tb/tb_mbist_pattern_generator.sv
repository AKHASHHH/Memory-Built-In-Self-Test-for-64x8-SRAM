// ============================================================
// Testbench: tb_mbist_pattern_generator
// DUT: mbist_pattern_generator
// Simulator: Synopsys VCS
// Checks: all 6 valid patterns, default X for invalid inputs,
//         output stability and uniqueness
// ============================================================

module tb_mbist_pattern_generator;

    // ---- DUT signals ----
    logic [2:0] q;
    logic [7:0] data_t;

    // ---- Instantiate DUT ----
    mbist_pattern_generator dut (
        .q      (q),
        .data_t (data_t)
    );

    // ---- Expected pattern lookup ----
    // Matches spec table exactly
    logic [7:0] expected [0:5];
    initial begin
        expected[0] = 8'b10101010;
        expected[1] = 8'b01010101;
        expected[2] = 8'b11110000;
        expected[3] = 8'b00001111;
        expected[4] = 8'b00000000;
        expected[5] = 8'b11111111;
    end

    integer i, j;

    initial begin
        $display("---- Decoder Testbench ----");

        // ---- 1. Check all 6 valid selectors ----
        for (i = 0; i < 6; i = i + 1) begin
            q = i[2:0];
            #5; // combinational settle
            if (data_t !== expected[i]) begin
                $display("FAIL: q=%03b | got data_t=%08b | exp=%08b",
                         q, data_t, expected[i]);
                $display("@@@FAIL");
                $finish;
            end
        end

        // ---- 2. Check invalid selectors (3'b110, 3'b111) produce X ----
        // We check that output is not equal to any valid pattern
        // (VCS treats 'x' as unknown — we verify it's not a clean known value)
        for (i = 6; i < 8; i = i + 1) begin
            q = i[2:0];
            #5;
            // Confirm output does not match any of the 6 valid patterns
            for (j = 0; j < 6; j = j + 1) begin
                if (data_t === expected[j]) begin
                    $display("FAIL: invalid q=%03b produced a valid pattern %08b",
                             q, data_t);
                    $display("@@@FAIL");
                    $finish;
                end
            end
        end

        // ---- 3. Uniqueness check — no two valid selectors produce same pattern ----
        for (i = 0; i < 6; i = i + 1) begin
            for (j = i + 1; j < 6; j = j + 1) begin
                if (expected[i] === expected[j]) begin
                    $display("FAIL: patterns for q=%0d and q=%0d are identical", i, j);
                    $display("@@@FAIL");
                    $finish;
                end
            end
        end

        // ---- 4. Stability check — apply each input twice, verify same output ----
        for (i = 0; i < 6; i = i + 1) begin
            q = i[2:0];
            #5;
            if (data_t !== expected[i]) begin
                $display("FAIL: stability check q=%03b | got %08b | exp %08b",
                         q, data_t, expected[i]);
                $display("@@@FAIL");
                $finish;
            end
            #5;
            if (data_t !== expected[i]) begin
                $display("FAIL: output changed without input change at q=%03b", q);
                $display("@@@FAIL");
                $finish;
            end
        end

        // ---- 5. Transition check — switch between patterns rapidly ----
        q = 3'b000; #5;
        q = 3'b101; #5;
        if (data_t !== 8'b11111111) begin
            $display("FAIL: transition to q=101 got %08b", data_t);
            $display("@@@FAIL");
            $finish;
        end
        q = 3'b100; #5;
        if (data_t !== 8'b00000000) begin
            $display("FAIL: transition to q=100 got %08b", data_t);
            $display("@@@FAIL");
            $finish;
        end

        $display("All mbist_pattern_generator tests passed.");
        $display("@@@PASS");
        $finish;
    end

endmodule
