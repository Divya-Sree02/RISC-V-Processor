
`timescale 1ns / 1ps

module IF_ID (
    input  logic        clk,
    input  logic        rst,
    input  logic        stall,
    input  logic        flush,

    // Inputs from Instruction Fetch (IF)
    input  logic [31:0] pc_in,
    input  logic [31:0] pc_plus4_in,
    input  logic [31:0] instr_in,

    // Outputs to Instruction Decode (ID)
    output logic [31:0] pc_out,
    output logic [31:0] pc_plus4_out,
    output logic [31:0] instr_out
);

    localparam logic [31:0] NOP = 32'h00000013;

    always_ff @(posedge clk) begin
        if (rst) begin
            pc_out       <= 32'b0;
            pc_plus4_out <= 32'b0;
            instr_out    <= NOP;
        end
        else if (flush) begin
            pc_out       <= 32'b0;
            pc_plus4_out <= 32'b0;
            instr_out    <= NOP;
        end
        else if (!stall) begin
            pc_out       <= pc_in;
            pc_plus4_out <= pc_plus4_in;
            instr_out    <= instr_in;
        end
        // Otherwise, hold all values during a stall.
    end

endmodule
