`timescale 1ns / 1ps

module tb_gpio;
    reg test_done = 1'b0;

    reg         clk;
    reg         reset;
    reg         read_en;
    reg         write_en;
    reg  [31:0] addr;
    reg  [31:0] wdata;
    wire [31:0] rdata;
    reg  [6:0]  sw_stable;
    reg         center_pressed;
    wire [13:0] led_codes;
    wire        win_flag;

    integer checks;
    integer errors;
    integer switch_value;

    gpio dut (
        .clk            (clk),
        .reset          (reset),
        .read_en        (read_en),
        .write_en       (write_en),
        .addr           (addr),
        .wdata          (wdata),
        .rdata          (rdata),
        .sw_stable      (sw_stable),
        .center_pressed (center_pressed),
        .led_codes      (led_codes),
        .win_flag       (win_flag)
    );

    // A 10 ns clock period. Test inputs change on falling edges.
    initial begin
        clk = 1'b0;
        while (!test_done) begin
            #5;
            if (!test_done) clk = ~clk;
        end
    end

    task check_outputs;
        input [13:0] expected_led;
        input        expected_win;
        begin
            checks = checks + 1;
            if ((led_codes !== expected_led) ||
                (win_flag !== expected_win)) begin
                errors = errors + 1;
                $display("FAIL at %0t: led=%h expected=%h, win=%b expected=%b",
                         $time, led_codes, expected_led, win_flag, expected_win);
            end
        end
    endtask

    task check_read;
        input [31:0] expected;
        begin
            checks = checks + 1;
            if (rdata !== expected) begin
                errors = errors + 1;
                $display("FAIL at %0t: addr=%h rdata=%h expected=%h",
                         $time, addr, rdata, expected);
            end
        end
    endtask

    task read_address;
        input [31:0] read_addr;
        input [31:0] expected;
        begin
            @(negedge clk);
            addr = read_addr;
            read_en = 1'b1;
            write_en = 1'b0;
            #1;
            check_read(expected);
            @(negedge clk);
            read_en = 1'b0;
        end
    endtask

    task write_address;
        input [31:0] write_addr;
        input [31:0] write_data;
        input [13:0] expected_led;
        input        expected_win;
        reg   [13:0] previous_led;
        reg          previous_win;
        begin
            @(negedge clk);
            previous_led = led_codes;
            previous_win = win_flag;
            addr = write_addr;
            wdata = write_data;
            read_en = 1'b0;
            write_en = 1'b1;

            // A write must not change the registers before the rising edge.
            #1;
            check_outputs(previous_led, previous_win);
            @(posedge clk);
            #1;
            check_outputs(expected_led, expected_win);

            @(negedge clk);
            write_en = 1'b0;
        end
    endtask

    initial begin
        reset = 1'b1;
        read_en = 1'b0;
        write_en = 1'b0;
        addr = 32'b0;
        wdata = 32'b0;
        sw_stable = 7'b0;
        center_pressed = 1'b0;
        checks = 0;
        errors = 0;

        $display("STEP 1: synchronous reset");
        repeat (2) @(posedge clk);
        #1;
        check_outputs(14'b0, 1'b0);
        check_read(32'b0);
        @(negedge clk);
        reset = 1'b0;

        $display("STEP 2: all 128 switch values and both button states");
        for (switch_value = 0; switch_value < 128;
             switch_value = switch_value + 1) begin
            @(negedge clk);
            sw_stable = switch_value[6:0];
            read_address(32'h0000_FFFC, switch_value);
        end
        read_address(32'h0000_FFF4, 32'b0);
        @(negedge clk);
        center_pressed = 1'b1;
        read_address(32'h0000_FFF4, 32'h0000_0001);

        // Combinational reads follow input changes without a clock edge.
        @(negedge clk);
        read_en = 1'b1;
        addr = 32'h0000_FFFC;
        sw_stable = 7'b0000100;
        #1;
        check_read(32'h0000_0004);
        sw_stable = 7'b1000000;
        #1;
        check_read(32'h0000_0040);
        read_en = 1'b0;
        #1;
        check_read(32'b0);

        $display("STEP 3: unsupported reads return zero");
        read_address(32'h0000_FF04, 32'b0);
        read_address(32'h0000_FF00, 32'b0);
        read_address(32'h0000_FF08, 32'b0);

        $display("STEP 4: independent LED and win register writes");
        // Initial board: [1, 1, 1, 0, 2, 2, 2], leftmost cell in bits [1:0].
        write_address(32'h0000_FF00, 32'h0000_2A15, 14'h2A15, 1'b0);
        write_address(32'h0000_FF08, 32'h0000_0001, 14'h2A15, 1'b1);
        // High data bits are discarded. Reserved two-bit LED code 3 is stored.
        write_address(32'h0000_FF00, 32'hFFFF_FFFF, 14'h3FFF, 1'b1);
        write_address(32'h0000_FF08, 32'hFFFF_FFFE, 14'h3FFF, 1'b0);
        // Goal board: [2, 2, 2, 0, 1, 1, 1].
        write_address(32'h0000_FF00, 32'h0000_152A, 14'h152A, 1'b0);

        $display("STEP 5: ignored writes and write-enable gating");
        write_address(32'h0000_FFFC, 32'b0, 14'h152A, 1'b0);
        write_address(32'h0000_FFF4, 32'b0, 14'h152A, 1'b0);
        write_address(32'h0000_FF04, 32'b0, 14'h152A, 1'b0);
        @(negedge clk);
        addr = 32'h0000_FF00;
        wdata = 32'b0;
        write_en = 1'b0;
        repeat (2) @(posedge clk);
        #1;
        check_outputs(14'h152A, 1'b0);
        @(negedge clk);
        addr = 32'h0000_FF08;
        wdata = 32'h0000_0001;
        @(posedge clk);
        #1;
        check_outputs(14'h152A, 1'b0);

        $display("STEP 6: reset timing and priority over a simultaneous write");
        write_address(32'h0000_FF08, 32'h0000_0001, 14'h152A, 1'b1);
        @(negedge clk);
        reset = 1'b1;
        write_en = 1'b1;
        addr = 32'h0000_FF00;
        wdata = 32'h0000_2A15;
        #1;
        check_outputs(14'h152A, 1'b1);
        @(posedge clk);
        #1;
        check_outputs(14'b0, 1'b0);
        @(negedge clk);
        reset = 1'b0;
        write_en = 1'b0;

        $display("STEP 7: writes still work after reset");
        write_address(32'h0000_FF00, 32'h0000_2A15, 14'h2A15, 1'b0);
        write_address(32'h0000_FF08, 32'h0000_0001, 14'h2A15, 1'b1);

        if (errors == 0) begin
            $display("PASS: all %0d GPIO checks passed.", checks);
            test_done = 1'b1;
            disable watchdog;
            $finish;
        end else begin
            $fatal(1, "FAIL: %0d of %0d GPIO checks failed.", errors, checks);
        end
    end

    // Bound the test so a missing clock or blocked task cannot run forever.
    initial begin : watchdog
        #100000;
        $fatal(1, "FAIL: test timed out.");
    end

endmodule
