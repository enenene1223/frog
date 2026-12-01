`timescale 1ns/1ps
module input_filter #(
    parameter integer DEBOUNCE_CYCLES = 1000000,
    parameter integer BUTTON_ACTIVE_LOW = 0
)(
    input wire clk, reset,
    input wire [6:0] sw_raw,
    input wire center_raw,
    output wire [6:0] sw_stable,
    output wire center_pressed,
    output reg inputs_ready
);
    localparam integer CW = (DEBOUNCE_CYCLES > 1) ? $clog2(DEBOUNCE_CYCLES+1) : 1;
    wire [7:0] normalized = {center_raw ^ (BUTTON_ACTIVE_LOW != 0), sw_raw};
    (* ASYNC_REG = "TRUE" *) reg [7:0] sync_first, sync_second;
    reg [1:0] sync_valid;
    reg [7:0] candidate, filtered, qualified;
    reg [CW-1:0] count [0:7];
    integer i;
    assign sw_stable = filtered[6:0];
    assign center_pressed = filtered[7];

    always @(posedge clk) begin
        if (reset) begin
            sync_first <= 0;
            sync_second <= 0;
            sync_valid <= 0;
        end else begin
            sync_first <= normalized;
            sync_second <= sync_first;
            sync_valid <= {sync_valid[0], 1'b1};
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            candidate <= 0;
            filtered <= 0;
            qualified <= 0;
            inputs_ready <= 0;
            for (i=0; i<8; i=i+1) count[i] <= 0;
        end else if (sync_valid[1]) begin
            for (i=0; i<8; i=i+1) begin
                if (sync_second[i] != candidate[i]) begin
                    candidate[i] <= sync_second[i];
                    count[i] <= 1;
                    if (DEBOUNCE_CYCLES == 1) begin
                        filtered[i] <= sync_second[i];
                        qualified[i] <= 1'b1;
                    end
                end else if (count[i] < DEBOUNCE_CYCLES) begin
                    count[i] <= count[i] + 1'b1;
                    if (count[i] == DEBOUNCE_CYCLES-1) begin
                        filtered[i] <= candidate[i];
                        qualified[i] <= 1'b1;
                    end
                end
            end
            // Latch once at startup. Normal input changes must not reset CPU.
            if (&qualified) inputs_ready <= 1'b1;
        end
    end
endmodule
