 
`timescale 1ns / 1ps

module MEM_WB (
    input  logic        clk,
    input  logic        rst,
    input  logic        flush,

    // Inputs from Memory (MEM)
    input  logic [31:0] pc_plus4_in,
    input  logic [31:0] alu_result_in,
    input  logic [31:0] mem_data_in,

    // Destination register
    input  logic [4:0]  rd_in,

    // Control signals
    input  logic        reg_write_in,
    input  logic [1:0]  result_src_in,

    // Outputs to Write-Back (WB)
    output logic [31:0] pc_plus4_out,
    output logic [31:0] alu_result_out,
    output logic [31:0] mem_data_out,

    output logic [4:0]  rd_out,

    output logic        reg_write_out,
    output logic [1:0]  result_src_out
);

    always_ff @(posedge clk) begin
        if (rst || flush) begin
            // Clear data
            pc_plus4_out   <= 32'b0;
            alu_result_out <= 32'b0;
            mem_data_out   <= 32'b0;

            rd_out         <= 5'b0;

            // Disable register write-back
            reg_write_out  <= 1'b0;
            result_src_out <= 2'b0;
        end
        else begin
            // Capture values from MEM
            pc_plus4_out   <= pc_plus4_in;
            alu_result_out <= alu_result_in;
            mem_data_out   <= mem_data_in;

            rd_out         <= rd_in;

            // Capture write-back controls
            reg_write_out  <= reg_write_in;
            result_src_out <= result_src_in;
        end
    end

endmodule
