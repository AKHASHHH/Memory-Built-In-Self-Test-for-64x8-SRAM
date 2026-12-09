`timescale 1ns/1ps
// Simulation-only alternative to rtl/sram_64x8.sv. One fault per run.
module sram_64x8 (
    input wire clk, cs, rwbar,
    input wire [5:0] ramaddr,
    input wire [7:0] ramin,
    output reg [7:0] ramout
);
    reg [7:0] ram [0:63];
    integer fault_kind=0, fault_addr=0, fault_bit=0;
    integer physical, b;
    reg [7:0] value;
    // 0 clean; 1 SA0; 2 SA1; 3 blocked 0->1; 4 blocked 1->0;
    // 5 address fault: logical fault_addr aliases physical address zero.
    task configure(input integer kind, address_index, bit_index, seed);
        integer a;
        begin
            fault_kind=kind; fault_addr=address_index; fault_bit=bit_index;
            for(a=0;a<64;a=a+1) ram[a]=8'((a*37)^seed);
            ramout=0;
        end
    endtask
    always @(posedge clk) if(cs) begin
        physical=(fault_kind==5 && int'(ramaddr)==fault_addr) ? 0 : int'(ramaddr);
        if(!rwbar) begin
            value=ramin;
            if(physical==fault_addr) begin
                case(fault_kind)
                    1: value[fault_bit]=0;
                    2: value[fault_bit]=1;
                    3: if(!ram[physical][fault_bit] && ramin[fault_bit]) value[fault_bit]=0;
                    4: if(ram[physical][fault_bit] && !ramin[fault_bit]) value[fault_bit]=1;
                    default: begin end
                endcase
            end
            ram[physical]<=value;
        end else begin
            value=ram[physical];
            if(physical==fault_addr) begin
                if(fault_kind==1) value[fault_bit]=0;
                if(fault_kind==2) value[fault_bit]=1;
            end
            ramout<=value;
        end
    end
endmodule
