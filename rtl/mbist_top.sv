// ============================================================
// Module: mbist_top
// Description: Top-level MBIST module integrating mbist_controller,
//              mbist_counter, mbist_pattern_generator, mbist_comparator, multiplexers,
//              and SRAM for memory self-test
// Parameters: size=6 (address width), length=8 (data width)
// ============================================================

module mbist_top #(
    parameter size   = 6,
    parameter length = 8
)(
    input  logic              clk,
    input  logic              rst,
    input  logic              start,
    input  logic              csin,
    input  logic              rwbarin,
    input  logic              opr,
    input  logic [size-1:0]   address,
    input  logic [length-1:0] datain,
    output logic [length-1:0] dataout,
    output logic              fail
);

    // ---- Internal signals ----
    logic              NbarT;
    logic              ctrl_ld;
    logic              cout;
    logic [9:0]        counter_q;
    logic [7:0]        decoder_data_t;
    logic              eq;
    logic              gt;
    logic              lt;
    logic [size-1:0]   mux_a_out;
    logic [length-1:0] mux_d_out;
    logic              rwbar_sel;
    logic              cs_sel;
    logic [7:0]        sram_ramout;

    // ---- Controller ----
    mbist_controller u_ctrl (
        .clk   (clk),
        .rst   (rst),
        .start (start),
        .cout  (cout),
        .NbarT (NbarT),
        .ld    (ctrl_ld)
    );

    // ---- Counter (length=10) ----
    // cen=NbarT, u_d=1, ld=ctrl_ld, d_in=0
    mbist_counter #(.length(10)) u_counter (
        .clk  (clk),
        .cen  (NbarT),
        .ld   (ctrl_ld),
        .u_d  (1'b1),
        .d_in (10'b0),
        .q    (counter_q),
        .cout (cout)
    );

    // ---- Decoder ----
    // q[9:7] selects pattern
    mbist_pattern_generator u_decoder (
        .q      (counter_q[9:7]),
        .data_t (decoder_data_t)
    );

    // ---- Address MUX (6-bit) ----
    mbist_mux #(.WIDTH(size)) u_mux_a (
        .normal_in (address),
        .bist_in   (counter_q[5:0]),
        .NbarT     (NbarT),
        .out       (mux_a_out)
    );

    // ---- Data MUX (8-bit) ----
    mbist_mux #(.WIDTH(length)) u_mux_d (
        .normal_in (datain),
        .bist_in   (decoder_data_t),
        .NbarT     (NbarT),
        .out       (mux_d_out)
    );

    // ---- rwbar and cs selection ----
    assign rwbar_sel = NbarT ? counter_q[6] : rwbarin;
    assign cs_sel    = NbarT ? 1'b1 : csin;

    // ---- SRAM ----
    sram_64x8 u_sram (
        .clk     (clk),
        .cs      (cs_sel),
        .rwbar   (rwbar_sel),
        .ramaddr (mux_a_out),
        .ramin   (mux_d_out),
        .ramout  (sram_ramout)
    );

    // ---- Comparator ----
    mbist_comparator u_comp (
        .data_t (decoder_data_t),
        .ramout (sram_ramout),
        .gt     (gt),
        .eq     (eq),
        .lt     (lt)
    );

    // ---- dataout ----
    assign dataout = sram_ramout;

    // ---- Fail logic ----
    logic temp_rw;

    always_ff @(posedge clk) begin
        temp_rw = NbarT ? counter_q[6] : rwbarin;
        if (NbarT && temp_rw && ~eq && opr)
            fail <= 1'b1;
        else
            fail <= 1'b0;
    end

endmodule
