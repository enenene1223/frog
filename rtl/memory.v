`timescale 1ns/1ps
module memory #(
    parameter ROM_FILE = "software/frog.mem"
)(
    input wire clk, reset, mem_valid, mem_write,
    input wire [31:0] mem_addr, mem_wdata,
    output reg [31:0] mem_rdata,
    output wire mem_ready,
    output wire gpio_read_en, gpio_write_en,
    input wire [31:0] gpio_rdata
);
    reg [31:0] rom [0:1023];
    reg [31:0] ram [0:1023];
    integer i;
    wire select_rom = mem_addr < 32'h1000;
    wire select_ram = mem_addr >= 32'h1000 && mem_addr < 32'h2000;
    wire select_gpio = mem_addr >= 32'hFF00 && mem_addr <= 32'hFFFF;
    assign mem_ready = mem_valid && !reset;
    assign gpio_read_en = !reset && mem_valid && !mem_write && select_gpio;
    assign gpio_write_en = !reset && mem_valid && mem_write && select_gpio;
    initial begin
        for (i=0; i<1024; i=i+1) rom[i]=0;
        $readmemh(ROM_FILE,rom);
    end
    always @(*) begin
        mem_rdata=0;
        if (mem_valid && !mem_write) begin
            if (select_rom) mem_rdata=rom[mem_addr[11:2]];
            else if (select_ram) mem_rdata=ram[mem_addr[11:2]];
            else if (select_gpio) mem_rdata=gpio_rdata;
        end
    end
    always @(posedge clk) begin
        if (!reset && mem_valid && mem_write && select_ram)
            ram[mem_addr[11:2]] <= mem_wdata;
    end
endmodule
