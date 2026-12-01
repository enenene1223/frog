`timescale 1ns/1ps
module tb_cpu;
    reg test_done = 1'b0;
    reg clk=0, reset=1;
    wire valid,write_access,fault;
    wire [31:0] address,wdata,pc,instr;
    wire [1:0] state;
    reg [31:0] rdata;
    reg [31:0] rom[0:1023];
    reg [31:0] ram[0:1023];
    reg [31:0] held_addr,held_data;
    reg held_write,pending=0;
    integer cycles=0,stores=0;
    wire ready=valid && (cycles%4 == 3);
    initial begin
        clk = 1'b0;
        while (!test_done) begin
            #5;
            if (!test_done) clk = ~clk;
        end
    end
    cpu dut(
        .clk(clk),.reset(reset),.mem_valid(valid),.mem_write(write_access),
        .mem_addr(address),.mem_wdata(wdata),.mem_rdata(rdata),.mem_ready(ready),
        .fault(fault),.debug_pc(pc),.debug_instr(instr),.debug_state(state)
    );
    initial $readmemh("cpu_test.mem",rom);
    always @(*) begin
        rdata=0;
        if(valid && !write_access) begin
            if(address<32'h1000) rdata=rom[address[11:2]];
            else if(address<32'h2000) rdata=ram[address[11:2]];
        end
    end
    always @(posedge clk) begin
        if(reset) begin cycles<=0; pending<=0; stores<=0; end
        else begin
            cycles<=cycles+1;
            if(fault) $fatal(1,"CPU fault pc=%h instruction=%h",pc,instr);
            if(pending) begin
                if(!valid || address !== held_addr ||
                   write_access !== held_write || wdata !== held_data)
                    $fatal(1,"Memory request changed while waiting");
            end
            pending<=valid && !ready;
            held_addr<=address; held_data<=wdata; held_write<=write_access;
            if(valid && ready && write_access) begin
                ram[address[11:2]]<=wdata;
                stores<=stores+1;
                if(address==32'h1000) begin
                    if(wdata !== 32'h600D || stores != 1)
                        $fatal(1,"CPU signature=%h preceding stores=%0d",wdata,stores);
                    $display("PASS: CPU all 16 instructions, signed boundaries, byte lanes and wait-state handshake (%0d cycles)",cycles);
                    test_done = 1'b1;
                    disable watchdog;
                    $finish;
                end
            end
        end
    end
    initial begin
        repeat(3) @(posedge clk);
        @(negedge clk); reset=0;
    end
    initial begin : watchdog #200000; $fatal(1,"CPU timeout"); end
endmodule
