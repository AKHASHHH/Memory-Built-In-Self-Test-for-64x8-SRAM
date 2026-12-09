`timescale 1ns/1ps
// Behavioral single-port SRAM: edge-triggered write, registered read.
// Read data holds when deselected or writing. No memory initialization/reset.
// Without a memory macro, synthesis maps this array into registers and logic.
module sram_64x8 (
    input wire clk, cs, rwbar,
    input wire [5:0] ramaddr,
    input wire [7:0] ramin,
    output reg [7:0] ramout
);
    reg [7:0] ram [0:63];
    always @(posedge clk) if (cs) begin
        if (!rwbar) ram[ramaddr] <= ramin;
        else ramout <= ram[ramaddr];
    end
endmodule
