`timescale 1ns/1ps
// Member A's ALU interface, with full XOR decode and overflow-safe signed SLT.
module alu(
    input wire [31:0] a, b,
    input wire [2:0] alucont,
    output reg [31:0] result,
    output wire zero, overflow
);
    always @(*) begin
        case (alucont)
            3'b000: result = a & b;
            3'b001: result = a | b;
            3'b010: result = a + b;
            3'b110: result = a - b;
            3'b100: result = a ^ b;
            3'b111: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            default: result = 0; // Shifts use the dedicated datapath.
        endcase
    end
    assign zero = (result == 0);
    assign overflow = (alucont == 3'b010) &&
                      (a[31] == b[31]) && (result[31] != a[31]);
endmodule
