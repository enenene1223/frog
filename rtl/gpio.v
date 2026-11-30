`timescale 1ns / 1ps

module gpio (
    input  wire        clk,
    input  wire        reset,
    input  wire        read_en,
    input  wire        write_en,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    output reg  [31:0] rdata,
    input  wire [6:0]  sw_stable,
    input  wire        center_pressed,
    output reg  [13:0] led_codes,
    output reg         win_flag
);

    localparam [31:0] ADDR_SWITCH = 32'h0000_FFFC;
    localparam [31:0] ADDR_CENTER = 32'h0000_FFF4;
    localparam [31:0] ADDR_LED    = 32'h0000_FF00;
    localparam [31:0] ADDR_WIN    = 32'h0000_FF08;

    // Combinational read: inputs are already synchronized and debounced.
    // Disabled reads and unsupported read addresses return zero.
    always @(*) begin
        rdata = 32'b0;
        if (read_en) begin
            case (addr)
                ADDR_SWITCH: rdata = {25'b0, sw_stable};
                ADDR_CENTER: rdata = {31'b0, center_pressed};
                default:     rdata = 32'b0;
            endcase
        end
    end

    // Synchronous, active-high reset has priority over writes.
    // A must assert write_en for each accepted write transaction.
    always @(posedge clk) begin
        if (reset) begin
            led_codes <= 14'b0;
            win_flag  <= 1'b0;
        end else if (write_en) begin
            case (addr)
                ADDR_LED: led_codes <= wdata[13:0];
                ADDR_WIN: win_flag  <= wdata[0];
                default: begin
                    // Writes to read-only or unmapped addresses are ignored.
                end
            endcase
        end
    end

endmodule
