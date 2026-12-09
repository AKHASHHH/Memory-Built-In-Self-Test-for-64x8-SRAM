`timescale 1ns/1ps
module tb_mbist_top;
    reg clk=0;
    always #5 clk=~clk;
    reg rst=1, start=0, algorithm_march=0, csin=0, rwbarin=1, opr=1;
    reg [5:0] address=0;
    reg [7:0] datain=0;
    wire [7:0] dataout, fail_expected, fail_actual;
    wire [5:0] fail_addr;
    wire fail,busy,done;
    mbist_top dut(.*);
`ifdef ENABLE_SVA
    mbist_properties properties (
        .clk(clk),.rst(rst),.start(start),.busy(busy),.done(done),.fail(fail),
        .mem_cs(dut.test_cs),.mem_write(dut.test_write),.compare_enable(opr),
        .mem_addr(dut.test_addr),.mem_wdata(dut.test_data),.mem_rdata(dataout),
        .fail_addr(fail_addr),.fail_expected(fail_expected),.fail_actual(fail_actual)
    );
`endif
`ifdef SDF_GLS
    reg [4095:0] sdf_path;
    initial begin
        if (!$value$plusargs("SDF=%s",sdf_path)) $fatal(1,"provide +SDF=path");
        $sdf_annotate(sdf_path,dut);
    end
`endif
    reg [14:0] patterns[0:767];
    reg [14:0] march[0:639];
    reg checking=0, run_algorithm;
    integer trace_index=0, read_count=0, write_count=0;
    integer cases=0, kind,a,b,alg,seed,cycles,expected_ops;
    integer reads_by_addr[0:63], writes_by_addr[0:63];
    reg [14:0] expected_op;
    reg reference_failure=0;
    reg [21:0] reference_tuple=0;
    reg sticky_seen;
    reg [21:0] first_failure;

    // Independent trace monitor observes actual SRAM port requests.
    // It does not consult engine phase, state, or address counters.
`ifndef GLS
    always @(posedge clk) if(checking && !rst && dut.mem_cs) begin
        if(trace_index >= (run_algorithm ? 640 : 768)) $fatal(1,"extra memory operation");
        expected_op=run_algorithm ? march[trace_index] : patterns[trace_index];
        if({dut.mem_write,dut.mem_addr,dut.mem_wdata} !== expected_op)
            $fatal(1,"trace mismatch operation=%0d got=%h expected=%h",trace_index,
                {dut.mem_write,dut.mem_addr,dut.mem_wdata},expected_op);
        if(dut.mem_write) begin write_count=write_count+1; writes_by_addr[dut.mem_addr]++; end
        else begin read_count=read_count+1; reads_by_addr[dut.mem_addr]++; end
        trace_index++;
        #1;
        if(!expected_op[14] && (^dataout === 1'bx)) $fatal(1,"unknown SRAM read data");
        if(!expected_op[14] && opr && dataout!==expected_op[7:0] && !reference_failure) begin
            reference_failure=1;
            reference_tuple={expected_op[13:8],expected_op[7:0],dataout};
        end
    end

`endif
    task tick; begin @(posedge clk); #2; end endtask
    task reset_dut;
        begin
            checking=0;
            @(negedge clk); rst=1; start=0; csin=0; opr=1;
            tick();
            if({busy,done,fail,fail_addr,fail_expected,fail_actual} !== 25'b0)
                $fatal(1,"reset status not cleared");
            @(negedge clk); rst=0;
        end
    endtask
    task normal_access;
        integer n;
        begin
            for(n=0;n<64;n++) begin
                @(negedge clk); csin=1; rwbarin=0; address=6'(n); datain=8'(n^8'hA5);
                tick();
            end
            for(n=0;n<64;n++) begin
                @(negedge clk); rwbarin=1; address=6'(n);
                tick();
                if(dataout !== 8'(n^8'hA5)) $fatal(1,"normal read mismatch %0d",n);
            end
            // A deselected write must not alter address zero.
            @(negedge clk); csin=0; rwbarin=0; address=0; datain=0;
            tick();
            @(negedge clk); csin=1; rwbarin=1;
            tick();
            if(dataout!==8'hA5) $fatal(1,"deselected write changed memory");
            @(negedge clk); csin=0;
        end
    endtask
    task run_bist(input integer use_march, fault_type, location, bit_index, run_seed, detect);
        integer n;
        begin
            reset_dut();
`ifdef FAULT_MODEL
            dut.u_sram.configure(fault_type,location,bit_index,run_seed);
`endif
            trace_index=0; read_count=0; write_count=0; run_algorithm=1'(use_march);
            for(n=0;n<64;n++) begin reads_by_addr[n]=0; writes_by_addr[n]=0; end
            sticky_seen=0; first_failure=0; reference_failure=0; reference_tuple=0;
            @(negedge clk); algorithm_march=1'(use_march); start=1;
            tick();
            if(busy!==1 || done!==0 || fail!==0) $fatal(1,"start status");
            checking=1;
            @(negedge clk); start=0;
            cycles=0;
            while(busy===1 && cycles<1600) begin
                // Host requests and algorithm changes during busy must not affect BIST.
                csin=1; rwbarin=0; address=6'(cycles); datain=8'(cycles^run_seed);
                algorithm_march=~run_algorithm;
                start=(cycles==11);
                tick(); cycles++;
                if((^{busy,done,fail})===1'bx) $fatal(1,"unknown status");
                if(sticky_seen && (!fail || {fail_addr,fail_expected,fail_actual}!==first_failure))
                    $fatal(1,"failure status was not sticky");
                if(fail && !sticky_seen) begin
                    sticky_seen=1; first_failure={fail_addr,fail_expected,fail_actual};
                    if(fault_type>=1 && fault_type<=4 && fail_addr!==6'(location))
                        $fatal(1,"incorrect first failure address");
`ifndef GLS
                    if(!reference_failure || first_failure!==reference_tuple) $fatal(1,"incorrect first-failure diagnostics");
`endif
                    if(fail_actual===fail_expected) $fatal(1,"failure without mismatch");
                end
                @(negedge clk);
            end
            checking=0; csin=0; start=0;
            expected_ops=(use_march!=0) ? 640 : 768;
            if(busy!==0 || done!==1 || cycles!=2*expected_ops )
                $fatal(1,"completion/operation count cycles=%0d ops=%0d",cycles,trace_index);
            if(fail!==1'(detect)) $fatal(1,"detection mismatch alg=%0d kind=%0d addr=%0d bit=%0d fail=%b expected=%0d",use_march,fault_type,location,bit_index,fail,detect);
`ifndef GLS
            if(trace_index!=expected_ops) $fatal(1,"missing memory operations");
            if(read_count!=((use_march!=0) ? 320 : 384) || write_count!=read_count)
                $fatal(1,"read/write count mismatch");
            for(n=0;n<64;n++)
                if(reads_by_addr[n]!=((use_march!=0) ? 5 : 6) || writes_by_addr[n]!=reads_by_addr[n])
                    $fatal(1,"address coverage hole %0d",n);
`endif
            repeat(2) begin tick(); if(done!==1 || busy!==0 || fail!==1'(detect)) $fatal(1,"idle status changed"); end
            cases++;
            $display("CASE,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",use_march,fault_type,location,bit_index,run_seed,fail,expected_ops,cycles);
        end
    endtask
    task reset_interrupt(input integer use_march, interrupt_cycle);
        begin
            reset_dut();
`ifdef FAULT_MODEL
            dut.u_sram.configure(0,0,0,42);
`endif
            @(negedge clk); algorithm_march=1'(use_march); start=1;
            tick();
            @(negedge clk); start=0;
            repeat(interrupt_cycle) tick();
            reset_dut();
            tick(); if(busy!==0 || done!==0 || fail!==0) $fatal(1,"abort failed");
        end
    endtask
    initial begin
        $readmemh("build/patterns.hex",patterns);
        $readmemh("build/march.hex",march);
        if($test$plusargs("VCD")) begin $dumpfile("build/mbist.vcd"); $dumpvars(0,tb_mbist_top); end
        reset_dut(); normal_access();
        for(alg=0;alg<2;alg++) begin
            for(seed=0;seed<4;seed++) run_bist(alg,0,0,0,seed,0);
            // Interrupt every algorithm element (both operation phases included).
            for(a=1;a<((alg!=0) ? 1280 : 1536);a=a+127) reset_interrupt(alg,a);
        end
`ifdef FAULT_MODEL
        if($test$plusargs("SMOKEFAULT")) run_bist(1,1,7,2,77,1);
        if($test$plusargs("CAMPAIGN")) begin
            for(alg=0;alg<2;alg++) begin
                for(kind=1;kind<=4;kind++)
                    for(a=0;a<64;a++) for(b=0;b<8;b++) run_bist(alg,kind,a,b,77,1);
                for(a=1;a<64;a++) run_bist(alg,5,a,0,77,alg);
            end
        end
`endif
        // Restart without reset must clear completion and the previous failure.
        checking=0;
        @(negedge clk); algorithm_march=1; start=1;
        tick(); if(busy!==1 || done!==0 || fail!==0) $fatal(1,"restart status not cleared");
        @(negedge clk); start=0;
        repeat(1280) tick();
        if(busy!==0 || done!==1) $fatal(1,"restart did not complete");
        reset_dut();
`ifdef FAULT_MODEL
        dut.u_sram.configure(1,0,0,0);
        @(negedge clk); algorithm_march=1; start=1; opr=0;
        tick(); @(negedge clk); start=0;
        repeat(1280) tick();
        if(done!==1 || fail!==0) $fatal(1,"compare-disable contract failed");
        reset_dut();
        dut.u_sram.configure(0,0,0,0);
`endif
        normal_access();
        $display("@@@PASS top cases=%0d",cases); $finish;
    end
    initial begin #100000000; $fatal(1,"global watchdog"); end
endmodule
