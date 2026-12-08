// ============================================================
// Module: mbist_mux
// Description: Parameterized 2:1 mbist_mux for MBIST system
//              Selects between normal operation and BIST inputs
//              NbarT=0: normal_in, NbarT=1: bist_in
// ============================================================

module mbist_mux #(
    parameter WIDTH = 8
)(
    input  logic [WIDTH-1:0] normal_in,
    input  logic [WIDTH-1:0] bist_in,
    input  logic             NbarT,
    output logic [WIDTH-1:0] out
);

    assign out = NbarT ? bist_in : normal_in;

endmodule
