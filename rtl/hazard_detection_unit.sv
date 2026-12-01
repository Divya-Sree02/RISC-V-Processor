 
`timescale 1ns / 1ps

module hazard_detection_unit (
    // Instruction currently in ID/EX
    input  logic        id_ex_mem_read,
    input  logic [4:0]  id_ex_rd,

    // Instruction currently in IF/ID
    input  logic [31:0] if_id_instr,

    // Stall request
    output logic        stall
);

    logic [6:0] opcode;
    logic [4:0] rs1;
    logic [4:0] rs2;
    logic       uses_rs1;
    logic       uses_rs2;

    localparam logic [6:0] OP_REG    = 7'b0110011;
    localparam logic [6:0] OP_IMM    = 7'b0010011;
    localparam logic [6:0] OP_LOAD   = 7'b0000011;
    localparam logic [6:0] OP_STORE  = 7'b0100011;
    localparam logic [6:0] OP_BRANCH = 7'b1100011;
    localparam logic [6:0] OP_JALR   = 7'b1100111;

    always_comb begin
        opcode = if_id_instr[6:0];
        rs1    = if_id_instr[19:15];
        rs2    = if_id_instr[24:20];

        // Default: assume neither source register is used.
        uses_rs1 = 1'b0;
        uses_rs2 = 1'b0;

        case (opcode)
            OP_REG: begin
                uses_rs1 = 1'b1;
                uses_rs2 = 1'b1;
            end

            OP_IMM, OP_LOAD, OP_JALR: begin
                uses_rs1 = 1'b1;
            end

            OP_STORE, OP_BRANCH: begin
                uses_rs1 = 1'b1;
                uses_rs2 = 1'b1;
            end

            default: begin
                // LUI, AUIPC, JAL and unsupported opcodes
                // do not use rs1 or rs2 as source operands.
            end
        endcase

        // Detect a load-use data hazard.
        stall = id_ex_mem_read &&
                (id_ex_rd != 5'd0) &&
                ((uses_rs1 && (rs1 == id_ex_rd)) ||
                 (uses_rs2 && (rs2 == id_ex_rd)));
    end

endmodule
