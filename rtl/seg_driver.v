`timescale 1ns/1ps
module seg_driver #(
    parameter integer SCAN_CYCLES = 100000
)(
    input wire clk, reset, win_flag,
    output reg [7:0] segments,
    output reg [3:0] digit_en
);
    localparam integer CW = (SCAN_CYCLES > 1) ? $clog2(SCAN_CYCLES) : 1;
    reg [CW-1:0] scan_count;
    reg [1:0] digit;
    always @(posedge clk) begin
        if (reset) begin
            scan_count <= 0;
            digit <= 0;
        end else if (scan_count == SCAN_CYCLES-1) begin
            scan_count <= 0;
            digit <= digit + 1'b1;
        end else scan_count <= scan_count + 1'b1;
    end
    // Active-high logical interface: {dp,g,f,e,d,c,b,a}.
    // digit 0 is rightmost; the visible word is s u c c.
    always @(*) begin
        segments = 0;
        digit_en = 0;
        if (!reset && win_flag) begin
            digit_en = 4'b0001 << digit;
            case (digit)
                2'd0, 2'd1: segments = 8'h58;
                2'd2: segments = 8'h1C;
                2'd3: segments = 8'h6D;
            endcase
        end
    end
endmodule
