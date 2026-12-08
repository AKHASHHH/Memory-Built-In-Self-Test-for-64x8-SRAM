// ============================================================
// Testbench: tb_sram_64x8
// DUT: sram_64x8
// Simulator: Synopsys VCS
// Tests: write/read, cs gating, rwbar gating, multiple addrs
// ============================================================

module tb_sram_64x8;

    logic       clk, cs, rwbar;
    logic [5:0] ramaddr;
    logic [7:0] ramin;
    logic [7:0] ramout;

    sram_64x8 dut (
        .clk     (clk),
        .cs      (cs),
        .rwbar   (rwbar),
        .ramaddr (ramaddr),
        .ramin   (ramin),
        .ramout  (ramout)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // ---- Task: write a value ----
    task automatic sram_write(
        input [5:0] addr,
        input [7:0] data
    );
        @(negedge clk);
        cs      = 1'b1;
        rwbar   = 1'b0;
        ramaddr = addr;
        ramin   = data;
        @(posedge clk); #1;
    endtask

    // ---- Task: read and check ----
    task automatic sram_read_check(
        input [5:0] addr,
        input [7:0] exp_data,
        input [63:0] test_num
    );
        @(negedge clk);
        cs      = 1'b1;
        rwbar   = 1'b1;
        ramaddr = addr;
        @(posedge clk); #1;
        // addr_reg is now loaded; ramout should reflect ram[addr_reg]
        // Need one more cycle for addr_reg to be registered then read
        // Actually: addr_reg updates on this posedge, ramout is combinational from addr_reg
        // So we need to wait for the registered addr_reg to take effect
        #1;
        if (ramout !== exp_data) begin
            $display("FAIL test %0d: addr=%0d | got ramout=%0h | exp=%0h",
                     test_num, addr, ramout, exp_data);
            $display("@@@FAIL");
            $finish;
        end
    endtask

    integer i;

    initial begin
        $display("---- SRAM Testbench ----");

        cs = 0; rwbar = 0; ramaddr = 0; ramin = 0;

        // ---- 1. Basic write then read ----
        sram_write(6'd0, 8'hAA);
        sram_read_check(6'd0, 8'hAA, 1);

        // ---- 2. Write to different address ----
        sram_write(6'd1, 8'h55);
        sram_read_check(6'd1, 8'h55, 2);

        // ---- 3. Verify addr 0 still holds its value ----
        sram_read_check(6'd0, 8'hAA, 3);

        // ---- 4. Write to max address ----
        sram_write(6'd63, 8'hFF);
        sram_read_check(6'd63, 8'hFF, 4);

        // ---- 5. Write to mid address ----
        sram_write(6'd32, 8'h12);
        sram_read_check(6'd32, 8'h12, 5);

        // ---- 6. Overwrite existing address ----
        sram_write(6'd0, 8'hBB);
        sram_read_check(6'd0, 8'hBB, 6);

        // ---- 7. cs=0 should not write ----
        @(negedge clk);
        cs      = 1'b0;
        rwbar   = 1'b0;
        ramaddr = 6'd0;
        ramin   = 8'hCC;
        @(posedge clk); #1;
        // Now read back with cs=1
        sram_read_check(6'd0, 8'hBB, 7); // should still be 0xBB

        // ---- 8. cs=0, rwbar=1 should output 0 ----
        @(negedge clk);
        cs      = 1'b0;
        rwbar   = 1'b1;
        ramaddr = 6'd0;
        @(posedge clk); #1;
        #1;
        if (ramout !== 8'b0) begin
            $display("FAIL test 8: cs=0 rwbar=1 should output 0, got ramout=%0h", ramout);
            $display("@@@FAIL");
            $finish;
        end

        // ---- 9. cs=1, rwbar=0 should output 0 (write mode) ----
        @(negedge clk);
        cs      = 1'b1;
        rwbar   = 1'b0;
        ramaddr = 6'd5;
        ramin   = 8'hDD;
        @(posedge clk); #1;
        #1;
        if (ramout !== 8'b0) begin
            $display("FAIL test 9: cs=1 rwbar=0 should output 0, got ramout=%0h", ramout);
            $display("@@@FAIL");
            $finish;
        end
        // Verify the write actually happened
        sram_read_check(6'd5, 8'hDD, 10);

        // ---- 10. Write to multiple sequential addresses then read all ----
        sram_write(6'd10, 8'h10);
        sram_write(6'd11, 8'h11);
        sram_write(6'd12, 8'h12);
        sram_write(6'd13, 8'h13);
        sram_read_check(6'd10, 8'h10, 11);
        sram_read_check(6'd11, 8'h11, 12);
        sram_read_check(6'd12, 8'h12, 13);
        sram_read_check(6'd13, 8'h13, 14);

        // ---- 11. Write all zeros ----
        sram_write(6'd20, 8'h00);
        sram_read_check(6'd20, 8'h00, 15);

        // ---- 12. Write all ones ----
        sram_write(6'd21, 8'hFF);
        sram_read_check(6'd21, 8'hFF, 16);

        $display("All SRAM tests passed.");
        $display("@@@PASS");
        $finish;
    end

endmodule
