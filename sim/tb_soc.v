`timescale 1ns/1ps
module tb_soc;
    reg test_done = 1'b0;
    reg clk=0,reset=1,center_raw=0;
    reg [6:0] sw_raw=7'b1010101;
    wire [6:0] leds;
    wire [7:0] segments;
    wire [3:0] digits;
    wire [13:0] codes;
    wire win,ready,fault;
    wire [31:0] pc,instr;
    wire [3:0] cpu_state;
    integer checks=0,i,index;
    integer moves[0:14];
    reg [13:0] expected[0:14];
    reg [3:0] seen_digits=0;
    initial begin
        clk = 1'b0;
        while (!test_done) begin
            #5;
            if (!test_done) clk = ~clk;
        end
    end
    soc_top #(
        .ROM_FILE("frog.mem"),.DEBOUNCE_CYCLES(4),
        .PWM_PERIOD(8),.DIM_CYCLES(2),.SCAN_CYCLES(3)
    ) dut(
        .clk(clk),.reset(reset),.sw_raw(sw_raw),.center_raw(center_raw),
        .led_out(leds),.segments(segments),.digit_en(digits),
        .debug_led_codes(codes),.debug_win(win),.debug_inputs_ready(ready),
        .debug_fault(fault),.debug_pc(pc),.debug_instr(instr),.debug_state(cpu_state)
    );
    always @(posedge clk)
        if(!reset && ready && fault) $fatal(1,"SoC CPU fault pc=%h instr=%h",pc,instr);
    task settle;
        begin repeat(1000) @(posedge clk); #1; end
    endtask
    task expect_board;
        input [13:0] expected_codes;
        input expected_win;
        integer k,right_count,left_count,empty_count;
        begin
            checks=checks+1;
            if(codes !== expected_codes || win !== expected_win)
                $fatal(1,"BOARD codes=%h expected=%h win=%b expected=%b pc=%h",
                       codes,expected_codes,win,expected_win,pc);
            right_count=0;left_count=0;empty_count=0;
            for(k=0;k<7;k=k+1) begin
                if(dut.storage.ram[k] !== {30'b0,expected_codes[k*2 +: 2]})
                    $fatal(1,"RAM cell %0d does not match expected board",k);
                case(dut.storage.ram[k])
                    0: empty_count=empty_count+1;
                    1: right_count=right_count+1;
                    2: left_count=left_count+1;
                    default: $fatal(1,"Invalid RAM cell");
                endcase
            end
            if(right_count!=3 || left_count!=3 || empty_count!=1)
                $fatal(1,"Board population invariant failed");
        end
    endtask
    task toggle_cell;
        input integer cell_index;
        begin
            @(negedge clk);
            sw_raw[cell_index]=~sw_raw[cell_index];
            settle();
        end
    endtask
    task solve_game;
        integer step_index;
        begin
            for(step_index=0;step_index<15;step_index=step_index+1) begin
                toggle_cell(moves[step_index]-1);
                expect_board(expected[step_index],step_index==14);
                $display("MOVE %0d: switch %0d, board=%h win=%b",
                         step_index+1,moves[step_index],codes,win);
                // Left-facing at cell 0 and right-facing at cell 6 cannot leave the board.
                if(step_index==6) begin
                    toggle_cell(0);
                    expect_board(expected[step_index],0);
                end
                if(step_index==9) begin
                    toggle_cell(6);
                    expect_board(expected[step_index],0);
                end
            end
        end
    endtask
    initial begin
        moves[0]=3; expected[0]=14'h2A45;
        moves[1]=5; expected[1]=14'h2865;
        moves[2]=6; expected[2]=14'h2265;
        moves[3]=4; expected[3]=14'h2625;
        moves[4]=2; expected[4]=14'h2661;
        moves[5]=1; expected[5]=14'h2664;
        moves[6]=3; expected[6]=14'h2646;
        moves[7]=5; expected[7]=14'h2466;
        moves[8]=7; expected[8]=14'h666;
        moves[9]=6; expected[9]=14'h1266;
        moves[10]=4; expected[10]=14'h1626;
        moves[11]=2; expected[11]=14'h1662;
        moves[12]=3; expected[12]=14'h164A;
        moves[13]=5; expected[13]=14'h146A;
        moves[14]=4; expected[14]=14'h152A;
        repeat(3) @(posedge clk);
        @(negedge clk);reset=0;
        settle();
        if(!ready) $fatal(1,"Inputs did not qualify");
        expect_board(14'h2A15,0);
        $display("STARTUP: nonzero physical switches accepted as baseline");

        toggle_cell(3);
        expect_board(14'h2A15,0);
        toggle_cell(0);
        expect_board(14'h2A15,0);
        @(negedge clk);sw_raw=sw_raw ^ 7'b0000011;
        settle();
        expect_board(14'h2A15,0);
        @(negedge clk);sw_raw[2]=~sw_raw[2];
        @(negedge clk);sw_raw[2]=~sw_raw[2];
        settle();
        expect_board(14'h2A15,0);
        $display("ILLEGAL INPUTS: empty, blocked, multi-switch and short glitch passed");

        solve_game();
        repeat(24) begin
            @(posedge clk);#1;
            case(digits)
                1: begin seen_digits[0]=1; if(segments!==8'h58) $fatal(1,"Display c0"); end
                2: begin seen_digits[1]=1; if(segments!==8'h58) $fatal(1,"Display c1"); end
                4: begin seen_digits[2]=1; if(segments!==8'h1C) $fatal(1,"Display u"); end
                8: begin seen_digits[3]=1; if(segments!==8'h6D) $fatal(1,"Display s"); end
                default:$fatal(1,"Display scan failed");
            endcase
        end
        if(seen_digits!==15) $fatal(1,"Display incomplete");
        toggle_cell(0);
        expect_board(14'h152A,1);

        @(negedge clk);center_raw=1;
        settle();
        expect_board(14'h2A15,0);
        @(negedge clk);sw_raw=~sw_raw;
        settle();
        expect_board(14'h2A15,0);
        @(negedge clk);center_raw=0;
        settle();
        expect_board(14'h2A15,0);
        toggle_cell(2);
        expect_board(14'h2A45,0);

        @(negedge clk);center_raw=1;
        settle();
        @(negedge clk);center_raw=0;
        settle();
        expect_board(14'h2A15,0);
        solve_game();
        $display("PASS: real CPU executed frog.mem; %0d board checks, two complete games, input edges, restart and succ scanning",checks);
        test_done = 1'b1;
        disable watchdog;
        $finish;
    end
    initial begin : watchdog #1000000;$fatal(1,"SOC timeout pc=%h instr=%h",pc,instr); end
endmodule
