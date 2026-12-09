`timescale 1ns/1ps
// One request cycle followed by one retirement cycle per memory operation.
// A synchronous read issued at edge N is compared at edge N+1.
module mbist_engine #(
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 8
)(
    input wire clk, rst, start, algorithm_march, compare_enable,
    input wire [DATA_WIDTH-1:0] mem_rdata,
    output wire mem_cs, mem_write,
    output reg [ADDR_WIDTH-1:0] mem_addr,
    output reg [DATA_WIDTH-1:0] mem_wdata,
    output wire busy,
    output reg done, fail,
    output reg [ADDR_WIDTH-1:0] fail_addr,
    output reg [DATA_WIDTH-1:0] fail_expected, fail_actual
);
    localparam IDLE=2'd0, ISSUE=2'd1, RETIRE=2'd2;
    localparam [ADDR_WIDTH-1:0] LAST_ADDR = {ADDR_WIDTH{1'b1}};
    reg [1:0] state;
    reg march;
    reg [3:0] phase;
    reg subop;
    reg op_write;
    reg [DATA_WIDTH-1:0] expected;
    wire descending = march && (phase==3 || phase==4);
    wire end_address = descending ? mem_addr==0 : mem_addr==LAST_ADDR;
    wire last_subop = !march || phase==0 || phase==5 || subop;
    wire last_phase = march ? phase==5 : phase==11;
    assign busy = state != IDLE;
    assign mem_cs = state == ISSUE;
    assign mem_write = op_write;

    function [DATA_WIDTH-1:0] background(input [2:0] selector);
        integer b;
        begin
            for (b=0; b<DATA_WIDTH; b=b+1)
                case(selector)
                    0: background[b] = b%2 != 0;
                    1: background[b] = b%2 == 0;
                    2: background[b] = b%8 >= 4;
                    3: background[b] = b%8 < 4;
                    4: background[b] = 0;
                    default: background[b] = 1;
                endcase
        end
    endfunction

    always @* begin
        op_write = 0;
        expected = 0;
        if (!march) begin
            op_write = !phase[0];
            expected = background(phase[3:1]);
        end else begin
            // March C-: w0; up(r0,w1); up(r1,w0);
            // down(r0,w1); down(r1,w0); r0. First/last sweeps ascend.
            case (phase)
                0: begin op_write=1; expected=0; end
                1,3: begin op_write=subop; expected=subop ? {DATA_WIDTH{1'b1}} : 0; end
                2,4: begin op_write=subop; expected=subop ? 0 : {DATA_WIDTH{1'b1}}; end
                default: begin op_write=0; expected=0; end
            endcase
        end
        mem_wdata = expected;
    end

    always @(posedge clk) begin
        if (rst) begin
            state<=IDLE; march<=0; phase<=0; subop<=0; mem_addr<=0;
            done<=0; fail<=0; fail_addr<=0; fail_expected<=0; fail_actual<=0;
        end else case(state)
            IDLE: if (start) begin
                march<=algorithm_march; phase<=0; subop<=0; mem_addr<=0;
                done<=0; fail<=0; fail_addr<=0; fail_expected<=0; fail_actual<=0;
                state<=ISSUE;
            end
            ISSUE: state<=RETIRE;
            RETIRE: begin
                if (!op_write && compare_enable && mem_rdata != expected) begin
                    fail<=1;
                    if (!fail) begin
                        fail_addr<=mem_addr; fail_expected<=expected; fail_actual<=mem_rdata;
                    end
                end
                if (!last_subop) begin subop<=1; state<=ISSUE; end
                else if (!end_address) begin
                    subop<=0;
                    mem_addr<=descending ? mem_addr-1'b1 : mem_addr+1'b1;
                    state<=ISSUE;
                end else if (!last_phase) begin
                    phase<=phase+1'b1; subop<=0;
                    mem_addr<=(march && (phase==2 || phase==3)) ? LAST_ADDR : 0;
                    state<=ISSUE;
                end else begin done<=1; state<=IDLE; end
            end
            default: state<=IDLE;
        endcase
    end
endmodule
