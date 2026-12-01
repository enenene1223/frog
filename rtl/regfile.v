`timescale 1ns/1ps
module regfile(
    input wire clk, reset, write_en,
    input wire [4:0] read_addr1, read_addr2, write_addr,
    input wire [31:0] write_data,
    output wire [31:0] read_data1, read_data2
);
    reg [31:0] registers [0:31];
    integer i;
    assign read_data1 = (read_addr1 == 0) ? 32'b0 : registers[read_addr1];
    assign read_data2 = (read_addr2 == 0) ? 32'b0 : registers[read_addr2];
    always @(posedge clk) begin
        if (reset) begin
            for (i=0; i<32; i=i+1) registers[i] <= 0;
        end else if (write_en && write_addr != 0)
            registers[write_addr] <= write_data;
    end
endmodule
