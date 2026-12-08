// ============================================================
// Module: mbist_counter
// Description: Parameterized synchronous up/down mbist_counter
//              with load and carry-out for MBIST system
// Parameter: length = 10 (default)
// ============================================================

module mbist_counter #(
    parameter length = 10
)(
    input  logic              clk,
    input  logic              cen,
    input  logic              ld,
    input  logic              u_d,
    input  logic [length-1:0] d_in,
    output logic [length-1:0] q,
    output logic              cout
);

    always_ff @(posedge clk) begin
        if (cen) begin
            if (ld) begin
                q    <= d_in;
                cout <= 1'b0;
            end else if (u_d) begin
                {cout, q} <= {1'b0, q} + 1'b1;
            end else begin
                if (q == {length{1'b0}}) begin
                    q    <= {length{1'b1}};
                    cout <= 1'b1;
                end else begin
                    q    <= q - 1'b1;
                    cout <= 1'b0;
                end
            end
        end
    end

endmodule
