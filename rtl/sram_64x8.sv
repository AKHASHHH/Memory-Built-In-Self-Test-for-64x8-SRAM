// ============================================================
// Module: sram_64x8
// Description: 64x8-bit single-port synchronous SRAM
//              Memory under test in the MBIST system
//              Write on posedge when cs=1, rwbar=0
//              Read output when cs=1, rwbar=1
// ============================================================

module sram_64x8 (
    input  logic       clk,
    input  logic       cs,
    input  logic       rwbar,
    input  logic [5:0] ramaddr,
    input  logic [7:0] ramin,
    output logic [7:0] ramout
);

    logic [7:0] ram [0:63];
    logic [5:0] addr_reg;

    always_ff @(posedge clk) begin
        if (cs) begin
            if (!rwbar)
                ram[ramaddr] <= ramin;
            addr_reg <= ramaddr;
        end
    end

    assign ramout = (cs && rwbar) ? ram[addr_reg] : 8'b0;

endmodule
