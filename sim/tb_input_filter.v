`timescale 1ns/1ps
module tb_input_filter;
    reg test_done = 1'b0;
    reg clk=0, reset=1;
    reg [6:0] sw_raw=7'b1010101;
    reg center_raw=0;
    wire [6:0] sw_stable;
    wire center_pressed, ready;
    wire [6:0] unused_switch;
    wire active_low_pressed, low_ready;
    reg low_raw=1;
    integer checks=0;
    initial begin
        clk = 1'b0;
        while (!test_done) begin
            #5;
            if (!test_done) clk = ~clk;
        end
    end
    input_filter #(.DEBOUNCE_CYCLES(4)) dut(
        .clk(clk),.reset(reset),.sw_raw(sw_raw),.center_raw(center_raw),
        .sw_stable(sw_stable),.center_pressed(center_pressed),.inputs_ready(ready)
    );
    input_filter #(.DEBOUNCE_CYCLES(1),.BUTTON_ACTIVE_LOW(1)) active_low(
        .clk(clk),.reset(reset),.sw_raw(7'b0),.center_raw(low_raw),
        .sw_stable(unused_switch),.center_pressed(active_low_pressed),.inputs_ready(low_ready)
    );
    task tick;
        input integer cycles;
        begin repeat(cycles) @(posedge clk); #1; end
    endtask
    task expect_inputs;
        input [6:0] switches;
        input button;
        begin
            checks=checks+1;
            if(sw_stable !== switches || center_pressed !== button)
                $fatal(1,"FILTER mismatch: switches=%b button=%b",sw_stable,center_pressed);
        end
    endtask
    initial begin
        tick(2);
        expect_inputs(0,0);
        if(ready !== 0) $fatal(1,"Ready asserted during reset");
        @(negedge clk); reset=0;
        tick(7);
        expect_inputs(7'b1010101,0);
        if(!ready || !low_ready || active_low_pressed) $fatal(1,"Startup qualification failed");

        @(negedge clk); sw_raw[0]=0;
        tick(5);
        expect_inputs(7'b1010101,0);
        tick(1);
        expect_inputs(7'b1010100,0);

        // A one-clock glitch on another channel must be rejected.
        @(negedge clk); sw_raw[6]=0;
        tick(1);
        @(negedge clk); sw_raw[6]=1;
        tick(8);
        expect_inputs(7'b1010100,0);

        @(negedge clk); center_raw=1; low_raw=0;
        tick(7);
        expect_inputs(7'b1010100,1);
        if(!active_low_pressed) $fatal(1,"Active-low normalization failed");
        tick(15);
        expect_inputs(7'b1010100,1);
        if(!ready) $fatal(1,"Ready dropped after startup");

        @(negedge clk); center_raw=0; low_raw=1;
        tick(7);
        expect_inputs(7'b1010100,0);
        if(active_low_pressed) $fatal(1,"Button release failed");
        @(negedge clk); reset=1;
        tick(1);
        expect_inputs(0,0);
        if(ready !== 0) $fatal(1,"Reset did not clear ready");
        $display("PASS: input_filter %0d state checks, startup, exact latency and both polarities",checks);
        test_done = 1'b1;
        disable watchdog;
        $finish;
    end
    initial begin : watchdog #10000; $fatal(1,"FILTER timeout"); end
endmodule
