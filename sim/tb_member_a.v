`timescale 1ns/1ps
// Retain member A's original CPU and IO programs as integration checks.
module tb_member_a;
    reg clk=0, reset=1, test_done=0;
    reg [6:0] switches=0;
    reg center=0;
    wire cpu_fault, io_fault, io_win;
    wire [13:0] io_codes;
    reg [31:0] expected[0:14];
    integer i;
    initial begin
        while(!test_done) begin #5; if(!test_done) clk=~clk; end
    end
    soc_top #(.ROM_FILE("member_a_cpu.mem"), .DEBOUNCE_CYCLES(1),
        .PWM_PERIOD(8), .DIM_CYCLES(2), .SCAN_CYCLES(3)) core(
        .clk(clk), .reset(reset), .sw_raw(7'b0), .center_raw(1'b0),
        .debug_fault(cpu_fault));
    soc_top #(.ROM_FILE("io_checks.mem"), .DEBOUNCE_CYCLES(1),
        .PWM_PERIOD(8), .DIM_CYCLES(2), .SCAN_CYCLES(3)) io(
        .clk(clk), .reset(reset), .sw_raw(switches), .center_raw(center),
        .debug_led_codes(io_codes), .debug_win(io_win), .debug_fault(io_fault));
    always @(posedge clk)
        if(!reset && (cpu_fault || io_fault)) $fatal(1,"CPU fault in member A program");
    task check_io;
        input [6:0] value;
        reg [13:0] want;
        integer k;
        begin
            @(negedge clk); switches=value;
            want=0;
            for(k=0;k<7;k=k+1) want[2*k]=value[k];
            repeat(3000) @(negedge clk);
            if(io_codes !== want || io_win !== 0)
                $fatal(1,"IO value=%h codes=%h expected=%h win=%b",value,io_codes,want,io_win);
        end
    endtask
    initial begin
        expected[0]='hCF; expected[1]='hF0; expected[2]=1;
        expected[3]='hC0; expected[4]='h18; expected[5]=5;
        expected[6]=2; expected[7]='hAA; expected[8]='h12345678;
        expected[9]='h78; expected[10]='h56; expected[11]='h34;
        expected[12]='h12; expected[13]=0; expected[14]='h5A;
        repeat(3) @(negedge clk);
        reset=0;
        repeat(2000) @(negedge clk);
        for(i=0;i<15;i=i+1)
            if(core.storage.ram[i] !== expected[i])
                $fatal(1,"Member A RAM[%0d]=%h expected=%h",i,core.storage.ram[i],expected[i]);
        check_io(0);
        check_io(7);
        check_io(127);
        center=1;
        check_io(0);
        $display("PASS: member A programs, 15 RAM results and four IO patterns");
        test_done=1;
        disable watchdog;
        $finish;
    end
    initial begin : watchdog #200000; $fatal(1,"Member A program timeout"); end
endmodule
