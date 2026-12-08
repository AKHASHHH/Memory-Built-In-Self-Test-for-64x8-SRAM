// ============================================================
`timescale 1ns/1ps
// Module: mbist_comparator
// Description: 8-bit mbist_comparator for MBIST system
//              Compares expected test data (data_t) against
//              actual SRAM read data (ramout)
// ============================================================

module mbist_comparator (
    input  logic [7:0] data_t,   // Expected data from mbist_pattern_generator
    input  logic [7:0] ramout,   // Actual data read from SRAM
    output logic       gt,       // 1 if data_t > ramout
    output logic       eq,       // 1 if data_t == ramout
    output logic       lt        // 1 if data_t < ramout
);

    // Pure combinational — no clock needed
    always_comb begin
        gt = (data_t > ramout);
        eq = (data_t == ramout);
        lt = (data_t < ramout);
    end

endmodule
