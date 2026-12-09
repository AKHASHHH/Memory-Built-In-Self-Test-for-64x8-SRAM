`timescale 1ns/1ps
// Simulation assertions, not a formal proof harness.
module mbist_properties (
    input wire clk,rst,start,busy,done,fail,mem_cs,mem_write,compare_enable,
    input wire [5:0] mem_addr,fail_addr,
    input wire [7:0] mem_wdata,mem_rdata,fail_expected,fail_actual
);
    a_reset: assert property (@(posedge clk) rst |=> !busy && !done && !fail);
    a_start: assert property (@(posedge clk) disable iff(rst)
        (!busy && start) |=> busy && !done && !fail);
    a_busy_done: assert property (@(posedge clk) disable iff(rst) busy |-> !done);
    a_done_sticky: assert property (@(posedge clk) disable iff(rst)
        (done && !start) |=> done);
    a_fail_sticky: assert property (@(posedge clk) disable iff(rst)
        (fail && (busy || !start)) |=> fail);
    a_first_failure_stable: assert property (@(posedge clk) disable iff(rst)
        (fail && (busy || !start)) |=> $stable({fail_addr,fail_expected,fail_actual}));
    a_request_owner: assert property (@(posedge clk) disable iff(rst) mem_cs |-> busy);
    a_request_gap: assert property (@(posedge clk) disable iff(rst) mem_cs |=> !mem_cs);
    a_retire_alignment: assert property (@(posedge clk) disable iff(rst)
        mem_cs |=> $stable({mem_addr,mem_wdata,mem_write}));
    a_known_status: assert property (@(posedge clk) disable iff(rst)
        !$isunknown({busy,done,fail}));
    a_mismatch_detected: assert property (@(posedge clk) disable iff(rst)
        ($past(mem_cs && !mem_write) && compare_enable && mem_rdata!=mem_wdata) |=> fail);
    a_known_read: assert property (@(posedge clk) disable iff(rst)
        $past(mem_cs && !mem_write) |-> !$isunknown(mem_rdata));
    c_pass: cover property (@(posedge clk) done && !fail);
    c_fail: cover property (@(posedge clk) done && fail);
endmodule
