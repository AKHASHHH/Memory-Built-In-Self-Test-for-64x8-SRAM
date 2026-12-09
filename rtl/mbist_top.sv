`timescale 1ns/1ps
// Fixed 64x8 integration; the engine separately supports other dimensions.
// Normal accesses while busy are ignored. BIST destroys memory contents.
module mbist_top #(
    parameter size=6,
    parameter length=8
)(
    input wire clk, rst, start, algorithm_march,
    input wire csin, rwbarin, opr,
    input wire [size-1:0] address,
    input wire [length-1:0] datain,
    output wire [length-1:0] dataout,
    output wire fail, busy, done,
    output wire [size-1:0] fail_addr,
    output wire [length-1:0] fail_expected, fail_actual
);
    wire test_cs, test_write;
    wire [size-1:0] test_addr;
    wire [length-1:0] test_data;
    wire mem_cs = !rst && (busy ? test_cs : csin);
    wire mem_write = busy ? test_write : !rwbarin;
    wire [size-1:0] mem_addr = busy ? test_addr : address;
    wire [length-1:0] mem_wdata = busy ? test_data : datain;
    wire [length-1:0] mem_rdata;
    assign dataout=mem_rdata;
    mbist_engine #(.ADDR_WIDTH(size), .DATA_WIDTH(length)) u_engine (
        .clk(clk), .rst(rst), .start(start), .algorithm_march(algorithm_march),
        .compare_enable(opr), .mem_rdata(mem_rdata), .mem_cs(test_cs),
        .mem_write(test_write), .mem_addr(test_addr), .mem_wdata(test_data),
        .busy(busy), .done(done), .fail(fail), .fail_addr(fail_addr),
        .fail_expected(fail_expected), .fail_actual(fail_actual)
    );
    sram_64x8 u_sram (
        .clk(clk), .cs(mem_cs), .rwbar(!mem_write), .ramaddr(mem_addr),
        .ramin(mem_wdata), .ramout(mem_rdata)
    );
endmodule
