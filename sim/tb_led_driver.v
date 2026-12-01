`timescale 1ns / 1ps

module tb_led_driver;
    reg test_done = 1'b0;

    localparam integer PWM_PERIOD = 8;
    localparam integer DIM_CYCLES = 2;
    localparam integer SAMPLES = PWM_PERIOD * 2;

    reg         clk;
    reg         reset;
    reg  [13:0] led_codes;
    wire [6:0]  led_out;

    integer checks;
    integer errors;
    integer cell_number;
    integer state_code;
    reg [13:0] single_cell_board;

    led_driver #(
        .PWM_PERIOD (PWM_PERIOD),
        .DIM_CYCLES (DIM_CYCLES)
    ) dut (
        .clk       (clk),
        .reset     (reset),
        .led_codes (led_codes),
        .led_out   (led_out)
    );

    initial begin
        clk = 1'b0;
        while (!test_done) begin
            #5;
            if (!test_done) clk = ~clk;
        end
    end

    task check_blank;
        begin
            checks = checks + 1;
            if (led_out !== 7'b0) begin
                errors = errors + 1;
                $display("FAIL at %0t: reset output=%b expected=0000000",
                         $time, led_out);
            end
        end
    endtask

    // Count on-cycles over two full periods, independently for every cell.
    // This checks mapping, blank/bright/dim states and counter wraparound.
    task measure_board;
        input [13:0] board;
        integer sample_number;
        integer index;
        integer high_cycles [0:6];
        integer expected_high;
        begin
            @(negedge clk);
            led_codes = board;
            for (index = 0; index < 7; index = index + 1)
                high_cycles[index] = 0;

            for (sample_number = 0; sample_number < SAMPLES;
                 sample_number = sample_number + 1) begin
                @(posedge clk);
                #1;
                checks = checks + 1;
                if ((^led_out) === 1'bx) begin
                    errors = errors + 1;
                    $display("FAIL at %0t: unknown LED output %b",
                             $time, led_out);
                end
                for (index = 0; index < 7; index = index + 1)
                    if (led_out[index] === 1'b1)
                        high_cycles[index] = high_cycles[index] + 1;
            end

            for (index = 0; index < 7; index = index + 1) begin
                case (board[index * 2 +: 2])
                    2'b01:  expected_high = SAMPLES;
                    2'b10:  expected_high = DIM_CYCLES * 2;
                    default: expected_high = 0;
                endcase
                checks = checks + 1;
                if (high_cycles[index] != expected_high) begin
                    errors = errors + 1;
                    $display("FAIL: board=%h cell=%0d high=%0d expected=%0d",
                             board, index, high_cycles[index], expected_high);
                end
            end
        end
    endtask

    initial begin
        reset = 1'b1;
        led_codes = 14'h3FFF;
        checks = 0;
        errors = 0;

        $display("STEP 1: reset blanks every LED");
        repeat (2) @(posedge clk);
        #1;
        check_blank();
        @(negedge clk);
        reset = 1'b0;

        $display("STEP 2: each of 7 positions with all 4 state codes");
        for (cell_number = 0; cell_number < 7;
             cell_number = cell_number + 1) begin
            for (state_code = 0; state_code < 4;
                 state_code = state_code + 1) begin
                single_cell_board = 14'b0;
                single_cell_board[cell_number * 2 +: 2] = state_code[1:0];
                measure_board(single_cell_board);
            end
        end

        $display("STEP 3: initial and goal boards");
        measure_board(14'h2A15);
        measure_board(14'h152A);

        $display("STEP 4: reset while a nonzero board is active");
        @(negedge clk);
        reset = 1'b1;
        @(posedge clk);
        #1;
        check_blank();
        @(negedge clk);
        reset = 1'b0;
        measure_board(14'h2A15);

        if (errors == 0) begin
            $display("PASS: all %0d LED driver checks passed.", checks);
            test_done = 1'b1;
            disable watchdog;
            $finish;
        end else begin
            $fatal(1, "FAIL: %0d of %0d LED checks failed.", errors, checks);
        end
    end

    initial begin : watchdog
        #100000;
        $fatal(1, "FAIL: LED driver test timed out.");
    end

endmodule
