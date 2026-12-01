`timescale 1ns/1ps
module alu(
    input wire [31:0] a, b,
    input wire [2:0] operation,
    input wire [4:0] shamt,
    output reg [31:0] result
);
    always @(*) begin
        case (operation)
            3'd0: result = a + b;
            3'd1: result = a & b;
            3'd2: result = a | b;
            3'd3: result = a ^ b;
            3'd4: result = b << shamt;
            3'd5: result = b >> shamt;
            3'd6: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
            default: result = 0;
        endcase
    end
endmodule
