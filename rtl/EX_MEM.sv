 
`timescale 1ns / 1ps

module EX_MEM (
    input  logic        clk,
    input  logic        rst,
    input  logic        flush,

    // Inputs from Execute (EX)
    input  logic [31:0] pc_plus4_in,
    input  logic [31:0] alu_result_in,
    input  logic [31:0] rs2_data_in,

    // Destination register and memory operation
    input  logic [4:0]  rd_in,
    input  logic [2:0]  funct3_in,

    // Control signals
    input  logic        reg_write_in,
    input  logic        mem_read_in,
    input  logic        mem_write_in,
    input  logic [1:0]  result_src_in,

    // Outputs to Memory (MEM)
    output logic [31:0] pc_plus4_out,
    output logic [31:0] alu_result_out,
    output logic [31:0] rs2_data_out,

    output logic [4:0]  rd_out,
    output logic [2:0]  funct3_out,

    output logic        reg_write_out,
    output logic        mem_read_out,
    output logic        mem_write_out,
    output logic [1:0]  result_src_out
);

    always_ff @(posedge clk) begin
        if (rst || flush) begin
            // Clear data fields
            pc_plus4_out   <= 32'b0;
            alu_result_out <= 32'b0;
            rs2_data_out   <= 32'b0;

            rd_out         <= 5'b0;
            funct3_out     <= 3'b0;

            // Disable memory and register writes
            reg_write_out  <= 1'b0;
            mem_read_out   <= 1'b0;
            mem_write_out  <= 1'b0;
            result_src_out <= 2'b0;
        end
        else begin
            // Pass execution results to MEM
            pc_plus4_out   <= pc_plus4_in;
            alu_result_out <= alu_result_in;
            rs2_data_out   <= rs2_data_in;

            rd_out         <= rd_in;
            funct3_out     <= funct3_in;

            // Pass control signals to MEM
            reg_write_out  <= reg_write_in;
            mem_read_out   <= mem_read_in;
            mem_write_out  <= mem_write_in;
            result_src_out <= result_src_in;
        end
    end

endmodule
