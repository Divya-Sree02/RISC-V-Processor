 
`timescale 1ns / 1ps

module forwarding_unit (
    // Source registers of the instruction in EX
    input  logic [4:0] rs1_ex,
    input  logic [4:0] rs2_ex,

    // Destination register of the instruction in EX/MEM
    input  logic [4:0] rd_mem,
    input  logic       reg_write_mem,
    input  logic [1:0] result_src_mem,

    // Destination register of the instruction in MEM/WB
    input  logic [4:0] rd_wb,
    input  logic       reg_write_wb,

    // Forwarding selections
    output logic [1:0] forward_a,
    output logic [1:0] forward_b
);

    // Forwarding selection:
    // 00 = use original register value
    // 10 = use EX/MEM result
    // 01 = use MEM/WB write-back value

    localparam logic [1:0] FWD_REG = 2'b00;
    localparam logic [1:0] FWD_WB  = 2'b01;
    localparam logic [1:0] FWD_MEM = 2'b10;

    always_comb begin
        forward_a = FWD_REG;
        forward_b = FWD_REG;

        // Forward operand A (rs1)
        if (reg_write_mem &&
            (rd_mem != 5'd0) &&
            (rd_mem == rs1_ex) &&
            (result_src_mem != 2'b01)) begin

            // EX/MEM has a usable non-load result
            forward_a = FWD_MEM;
        end
        else if (reg_write_wb &&
                 (rd_wb != 5'd0) &&
                 (rd_wb == rs1_ex)) begin

            // Use the selected write-back result
            forward_a = FWD_WB;
        end

        // Forward operand B (rs2)
        if (reg_write_mem &&
            (rd_mem != 5'd0) &&
            (rd_mem == rs2_ex) &&
            (result_src_mem != 2'b01)) begin

            // EX/MEM has a usable non-load result
            forward_b = FWD_MEM;
        end
        else if (reg_write_wb &&
                 (rd_wb != 5'd0) &&
                 (rd_wb == rs2_ex)) begin

            // Use the selected write-back result
            forward_b = FWD_WB;
        end
    end

endmodule
