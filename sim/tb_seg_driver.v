`timescale 1ns/1ps
module tb_seg_driver;
    reg test_done = 1'b0;
    reg clk=0, reset=1, win_flag=0;
    wire [7:0] segments;
    wire [3:0] digit_en;
    reg [3:0] seen=0;
    integer i,checks=0;
    initial begin
        clk = 1'b0;
        while (!test_done) begin
            #5;
            if (!test_done) clk = ~clk;
        end
    end
    seg_driver #(.SCAN_CYCLES(3)) dut(
        .clk(clk),.reset(reset),.win_flag(win_flag),.segments(segments),.digit_en(digit_en)
    );
    initial begin
        repeat(2) @(posedge clk);
        #1;
        if(segments !== 0 || digit_en !== 0) $fatal(1,"Display reset failed");
        @(negedge clk); reset=0;
        repeat(5) @(posedge clk);
        #1;
        if(segments !== 0 || digit_en !== 0) $fatal(1,"Display must be blank");
        @(negedge clk); win_flag=1;
        for(i=0;i<24;i=i+1) begin
            @(posedge clk); #1;
            case(digit_en)
                4'b0001: begin seen[0]=1; if(segments !== 8'h58) $fatal(1,"Right c failed"); end
                4'b0010: begin seen[1]=1; if(segments !== 8'h58) $fatal(1,"Left c failed"); end
                4'b0100: begin seen[2]=1; if(segments !== 8'h1C) $fatal(1,"u failed"); end
                4'b1000: begin seen[3]=1; if(segments !== 8'h6D) $fatal(1,"s failed"); end
                default: $fatal(1,"Digit selection is not one-hot");
            endcase
            checks=checks+1;
        end
        if(seen !== 4'b1111) $fatal(1,"Scan did not visit all digits");
        @(negedge clk); win_flag=0; #1;
        if(segments !== 0 || digit_en !== 0) $fatal(1,"Win clear failed");
        $display("PASS: seg_driver %0d scan checks and blanking",checks);
        test_done = 1'b1;
        disable watchdog;
        $finish;
    end
    initial begin : watchdog #10000; $fatal(1,"SEG timeout"); end
endmodule
