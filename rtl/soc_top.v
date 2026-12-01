`timescale 1ns/1ps
module soc_top #(
    parameter ROM_FILE = "software/frog.mem",
    parameter integer DEBOUNCE_CYCLES = 1000000,
    parameter integer PWM_PERIOD = 100000,
    parameter integer DIM_CYCLES = 25000,
    parameter integer SCAN_CYCLES = 100000,
    parameter integer BUTTON_ACTIVE_LOW = 0
)(
    input wire clk, reset,
    input wire [6:0] sw_raw,
    input wire center_raw,
    output wire [6:0] led_out,
    output wire [7:0] segments,
    output wire [3:0] digit_en,
    output wire [13:0] debug_led_codes,
    output wire debug_win, debug_inputs_ready, debug_fault,
    output wire [31:0] debug_pc, debug_instr,
    output wire [3:0] debug_state
);
    wire [6:0] switches;
    wire center;
    wire valid, write_access, ready, read_en, write_en;
    wire [31:0] address, write_data, read_data, gpio_read_data;
    wire cpu_reset = reset || !debug_inputs_ready;
    input_filter #(
        .DEBOUNCE_CYCLES(DEBOUNCE_CYCLES), .BUTTON_ACTIVE_LOW(BUTTON_ACTIVE_LOW)
    ) inputs(
        .clk(clk), .reset(reset), .sw_raw(sw_raw), .center_raw(center_raw),
        .sw_stable(switches), .center_pressed(center),
        .inputs_ready(debug_inputs_ready)
    );
    cpu processor(
        .clk(clk), .reset(cpu_reset), .mem_valid(valid), .mem_write(write_access),
        .mem_addr(address), .mem_wdata(write_data),
        .mem_rdata(read_data), .mem_ready(ready), .fault(debug_fault),
        .debug_pc(debug_pc), .debug_instr(debug_instr), .debug_state(debug_state)
    );
    memory #(.ROM_FILE(ROM_FILE)) storage(
        .clk(clk), .reset(reset), .mem_valid(valid), .mem_write(write_access),
        .mem_addr(address), .mem_wdata(write_data), .mem_rdata(read_data),
        .mem_ready(ready), .gpio_read_en(read_en), .gpio_write_en(write_en),
        .gpio_rdata(gpio_read_data)
    );
    gpio ports(
        .clk(clk), .reset(reset), .read_en(read_en), .write_en(write_en),
        .addr(address), .wdata(write_data), .rdata(gpio_read_data),
        .sw_stable(switches), .center_pressed(center),
        .led_codes(debug_led_codes), .win_flag(debug_win)
    );
    led_driver #(.PWM_PERIOD(PWM_PERIOD),.DIM_CYCLES(DIM_CYCLES)) lights(
        .clk(clk), .reset(reset), .led_codes(debug_led_codes), .led_out(led_out)
    );
    seg_driver #(.SCAN_CYCLES(SCAN_CYCLES)) display(
        .clk(clk), .reset(reset), .win_flag(debug_win),
        .segments(segments), .digit_en(digit_en)
    );
endmodule
