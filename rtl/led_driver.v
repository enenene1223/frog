`timescale 1ns / 1ps

module led_driver #(
    parameter integer PWM_PERIOD = 100000,
    parameter integer DIM_CYCLES = 25000
) (
    input  wire        clk,
    input  wire        reset,
    input  wire [13:0] led_codes,
    output reg  [6:0]  led_out
);

    // Valid parameters: PWM_PERIOD >= 1, 0 <= DIM_CYCLES <= PWM_PERIOD.
    // At 100 MHz the defaults give 1 kHz PWM with 25% dim duty cycle.
    localparam integer COUNTER_WIDTH =
        (PWM_PERIOD > 1) ? $clog2(PWM_PERIOD) : 1;

    reg [COUNTER_WIDTH-1:0] pwm_counter;
    wire dim_on;
    integer cell_index;

    always @(posedge clk) begin
        if (reset) begin
            pwm_counter <= 0;
        end else if (pwm_counter == PWM_PERIOD - 1) begin
            pwm_counter <= 0;
        end else begin
            pwm_counter <= pwm_counter + 1'b1;
        end
    end

    assign dim_on = (pwm_counter < DIM_CYCLES);

    // Logical LEDs are active high. led_out[0] is the leftmost game cell.
    // Board-level constraints must preserve this left-to-right mapping.
    always @(*) begin
        led_out = 7'b0;
        if (!reset) begin
            for (cell_index = 0; cell_index < 7;
                 cell_index = cell_index + 1) begin
                case (led_codes[cell_index * 2 +: 2])
                    2'b01:  led_out[cell_index] = 1'b1;
                    2'b10:  led_out[cell_index] = dim_on;
                    default: led_out[cell_index] = 1'b0;
                endcase
            end
        end
    end

endmodule
