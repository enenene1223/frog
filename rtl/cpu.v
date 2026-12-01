`timescale 1ns/1ps
// Integrated member A CPU: separate controller/datapath and ready/valid support.
module cpu(
    input wire clk, reset,
    output wire mem_valid, mem_write,
    output wire [31:0] mem_addr, mem_wdata,
    input wire [31:0] mem_rdata,
    input wire mem_ready,
    output reg fault,
    output wire [31:0] debug_pc, debug_instr,
    output wire [3:0] debug_state
);
    wire pcen, iord, irwrite, c_read, c_write, regwrite;
    wire fetch, branch_sign, aluout_en, operands_en, mdrwrite, zero, overflow;
    wire [1:0] pcsource, alusrca, alusrcb, aluop, regdst, memtoreg;
    wire [31:0] pc, effective_address, instruction;
    wire [5:0] op = instruction[31:26];
    wire [5:0] funct = instruction[5:0];
    wire active = !reset && !fault;
    wire supported_rtype = funct == 6'h20 || funct == 6'h24 ||
        funct == 6'h25 || funct == 6'h26 || funct == 6'h00 ||
        funct == 6'h02 || funct == 6'h2A;
    wire supported = (op == 0 && supported_rtype) ||
        op == 6'h08 || op == 6'h0C || op == 6'h0D ||
        op == 6'h04 || op == 6'h05 || op == 6'h02 ||
        op == 6'h23 || op == 6'h24 || op == 6'h2B;
    wire illegal_instruction = debug_state == 1 && !supported;
    wire signed_add = (debug_state == 8 && funct == 6'h20) ||
                      (debug_state == 10 && op == 6'h08);
    wire bad_alignment = iord && (op == 6'h23 || op == 6'h2B) &&
                         effective_address[1:0] != 0;
    wire access_allowed = active && !bad_alignment;

    controller cont(
        .clk(clk), .reset(reset), .mem_ready(mem_ready), .halt(fault),
        .op(op), .funct(funct), .zero(zero),
        .pcen(pcen), .pcsource(pcsource), .iord(iord), .irwrite(irwrite),
        .memread(c_read), .memwrite(c_write), .alusrca(alusrca),
        .alusrcb(alusrcb), .aluop(aluop), .regwrite(regwrite),
        .regdst(regdst), .memtoreg(memtoreg), .fetch(fetch),
        .branch_sign(branch_sign), .aluout_en(aluout_en),
        .operands_en(operands_en), .mdrwrite(mdrwrite),
        .debug_state(debug_state)
    );
    datapath dp(
        .clk(clk), .reset(reset), .mem_rdata(mem_rdata),
        .operands_en(operands_en && active), .mdrwrite(mdrwrite && access_allowed),
        .pcen(pcen && active), .pcsource(pcsource), .iord(iord),
        .irwrite(irwrite && active), .alusrca(alusrca), .alusrcb(alusrcb),
        .aluop(aluop), .regwrite(regwrite && active), .regdst(regdst),
        .memtoreg(memtoreg), .fetch(fetch), .branch_sign(branch_sign),
        .aluout_en(aluout_en && active), .pc_out(pc),
        .alu_out_mem(effective_address), .mem_wdata(mem_wdata),
        .instr_out(instruction), .zero_out(zero), .overflow_out(overflow)
    );
    assign mem_valid = access_allowed && (c_read || c_write);
    assign mem_write = access_allowed && c_write;
    assign mem_addr = iord ? effective_address : pc;
    assign debug_pc = pc;
    assign debug_instr = instruction;
    always @(posedge clk) begin
        if (reset) fault <= 0;
        else if (illegal_instruction || (signed_add && overflow) || bad_alignment)
            fault <= 1;
    end
endmodule
