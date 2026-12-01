`timescale 1ns/1ps
module tb_memory;
    reg test_done = 1'b0;
    reg clk=0,reset=1,valid=0,write_access=0;
    reg [31:0] address=0,wdata=0;
    wire [31:0] rdata;
    wire ready,gpio_read,gpio_write;
    integer checks=0;
    initial begin
        clk = 1'b0;
        while (!test_done) begin
            #5;
            if (!test_done) clk = ~clk;
        end
    end
    memory #(.ROM_FILE("cpu_test.mem")) dut(
        .clk(clk),.reset(reset),.mem_valid(valid),.mem_write(write_access),
        .mem_addr(address),.mem_wdata(wdata),.mem_rdata(rdata),.mem_ready(ready),
        .gpio_read_en(gpio_read),.gpio_write_en(gpio_write),.gpio_rdata(32'h55)
    );
    task read_check;
        input [31:0] a,expected;
        begin
            @(negedge clk); valid=1;write_access=0;address=a; #1;
            checks=checks+1;
            if(!ready || rdata !== expected) $fatal(1,"MEM read %h got %h expected %h",a,rdata,expected);
        end
    endtask
    task write_word;
        input [31:0] a,d;
        begin
            @(negedge clk);valid=1;write_access=1;address=a;wdata=d;
            @(posedge clk); #1;
            @(negedge clk);valid=0;write_access=0;
        end
    endtask
    initial begin
        repeat(2) @(posedge clk); #1;
        if(ready || gpio_read || gpio_write) $fatal(1,"MEM reset gating");
        @(negedge clk);reset=0;
        read_check(0,32'h34101000);
        write_word(32'h1000,32'h89ABCDEF);
        read_check(32'h1000,32'h89ABCDEF);
        write_word(0,32'hDEADBEEF);
        read_check(0,32'h34101000);
        read_check(32'hFFFC,32'h55);
        if(!gpio_read || gpio_write) $fatal(1,"MMIO read decode");
        @(negedge clk);write_access=1;address=32'hFF00;#1;
        if(!gpio_write || gpio_read) $fatal(1,"MMIO write decode");
        @(negedge clk);reset=1;#1;
        if(ready || gpio_write || gpio_read) $fatal(1,"Reset must gate MMIO");
        $display("PASS: memory %0d reads, RAM writes, ROM protection, MMIO and reset",checks);
        test_done = 1'b1;
        disable watchdog;
        $finish;
    end
    initial begin : watchdog #10000; $fatal(1,"MEM timeout"); end
endmodule
