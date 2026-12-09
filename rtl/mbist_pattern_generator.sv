`timescale 1ns/1ps
// ============================================================
// Module: mbist_pattern_generator
// Description: Combinational 3-to-8 pattern mbist_pattern_generator for MBIST
//              Translates 3-bit selector into predefined 8-bit
//              test data backgrounds. Fault detection must be measured
//              for a specified operation sequence and fault model.
// ============================================================

module mbist_pattern_generator (
    input  logic [2:0] q,       // Pattern selector code
    output logic [7:0] data_t   // Corresponding 8-bit test pattern
);

    always_comb begin
        case (q)
            3'b000: data_t = 8'b10101010;
            3'b001: data_t = 8'b01010101;
            3'b010: data_t = 8'b11110000;
            3'b011: data_t = 8'b00001111;
            3'b100: data_t = 8'b00000000;
            3'b101: data_t = 8'b11111111;
            default: data_t = 8'bxxxxxxxx; // Invalid selector
        endcase
    end

endmodule
