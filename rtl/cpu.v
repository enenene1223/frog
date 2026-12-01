`timescale 1ns/1ps
// Reference multicycle CPU. State control and datapath are kept in this module.
module cpu(
    input wire clk, reset,
    output wire mem_valid, mem_write,
    output wire [31:0] mem_addr, mem_wdata,
    input wire [31:0] mem_rdata,
    input wire mem_ready,
    output reg fault,
    output wire [31:0] debug_pc, debug_instr,
    output wire [1:0] debug_state
);
    localparam FETCH=2'd0, EXECUTE=2'd1, ACCESS=2'd2, STOP=2'd3;
    reg [1:0] state;
    reg [31:0] pc, instruction, access_addr, access_data;
    reg access_write;
    wire [5:0] opcode = instruction[31:26];
    wire [5:0] funct = instruction[5:0];
    wire [31:0] rs_data, rt_data;
    wire [31:0] signed_imm = {{16{instruction[15]}},instruction[15:0]};
    wire [31:0] pc_plus4 = pc + 4;
    reg [2:0] alu_operation;
    reg [31:0] alu_b;
    wire [31:0] alu_result;
    reg decoded_write, decoded_valid, arithmetic_add;
    reg [4:0] decoded_dest;
    wire is_load = opcode == 6'h23 || opcode == 6'h24;
    wire is_store = opcode == 6'h2B;
    wire is_memory = is_load || is_store;
    wire overflow = arithmetic_add &&
                    (rs_data[31] == alu_b[31]) &&
                    (alu_result[31] != rs_data[31]);
    wire misaligned = (opcode == 6'h23 || is_store) && (alu_result[1:0] != 0);
    wire [31:0] byte_data = mem_rdata >> {access_addr[1:0],3'b000};
    wire rf_write = !reset &&
        ((state == EXECUTE && decoded_write && decoded_valid && !overflow) ||
         (state == ACCESS && mem_ready && is_load));
    wire [4:0] rf_dest = (state == ACCESS) ? instruction[20:16] : decoded_dest;
    wire [31:0] rf_data = (state == ACCESS) ?
        ((opcode == 6'h24) ? {24'b0,byte_data[7:0]} : mem_rdata) : alu_result;

    assign debug_pc = pc;
    assign debug_instr = instruction;
    assign debug_state = state;
    assign mem_valid = !reset && (state == FETCH || state == ACCESS);
    assign mem_write = state == ACCESS && access_write;
    assign mem_addr = (state == FETCH) ? pc : access_addr;
    assign mem_wdata = access_data;

    regfile rf(
        .clk(clk), .reset(reset), .write_en(rf_write),
        .read_addr1(instruction[25:21]), .read_addr2(instruction[20:16]),
        .write_addr(rf_dest), .write_data(rf_data),
        .read_data1(rs_data), .read_data2(rt_data)
    );
    alu arithmetic(
        .a(rs_data), .b(alu_b), .operation(alu_operation),
        .shamt(instruction[10:6]), .result(alu_result)
    );

    always @(*) begin
        alu_operation = 0;
        alu_b = rt_data;
        decoded_write = 0;
        decoded_valid = 1;
        arithmetic_add = 0;
        decoded_dest = instruction[20:16];
        case (opcode)
            6'h00: begin
                decoded_dest = instruction[15:11];
                decoded_write = 1;
                case (funct)
                    6'h20: begin alu_operation=0; arithmetic_add=1; end
                    6'h24: alu_operation=1;
                    6'h25: alu_operation=2;
                    6'h26: alu_operation=3;
                    6'h00: alu_operation=4;
                    6'h02: alu_operation=5;
                    6'h2A: alu_operation=6;
                    default: begin decoded_valid=0; decoded_write=0; end
                endcase
            end
            6'h08: begin
                decoded_write=1; alu_b=signed_imm; arithmetic_add=1;
            end
            6'h0C: begin
                decoded_write=1; alu_operation=1; alu_b={16'b0,instruction[15:0]};
            end
            6'h0D: begin
                decoded_write=1; alu_operation=2; alu_b={16'b0,instruction[15:0]};
            end
            6'h23, 6'h24, 6'h2B: alu_b=signed_imm;
            6'h04, 6'h05, 6'h02: begin end
            default: decoded_valid=0;
        endcase
    end

    always @(posedge clk) begin
        if (reset) begin
            state <= FETCH;
            pc <= 0;
            instruction <= 0;
            access_addr <= 0;
            access_data <= 0;
            access_write <= 0;
            fault <= 0;
        end else begin
            case (state)
                FETCH: if (mem_ready) begin
                    instruction <= mem_rdata;
                    state <= EXECUTE;
                end
                EXECUTE: begin
                    if (!decoded_valid || overflow || misaligned) begin
                        fault <= 1;
                        state <= STOP;
                    end else if (is_memory) begin
                        access_addr <= alu_result;
                        access_data <= rt_data;
                        access_write <= is_store;
                        state <= ACCESS;
                    end else begin
                        pc <= pc_plus4;
                        if ((opcode == 6'h04 && rs_data == rt_data) ||
                            (opcode == 6'h05 && rs_data != rt_data))
                            pc <= pc_plus4 + (signed_imm << 2);
                        if (opcode == 6'h02)
                            pc <= {pc_plus4[31:28],instruction[25:0],2'b00};
                        state <= FETCH;
                    end
                end
                ACCESS: if (mem_ready) begin
                    pc <= pc_plus4;
                    state <= FETCH;
                end
                default: state <= STOP;
            endcase
        end
    end
endmodule
