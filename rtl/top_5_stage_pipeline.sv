 `timescale 1ns / 1ps

module top_5_stage_pipeline #(
    parameter IMEM_DEPTH = 256,
    parameter DMEM_DEPTH = 256,
    parameter PROGRAM_FILE =
        "D:/PROJECTS/RISCV_rv32i_5stage/riscv_rv32i.srcs/sources_1/new/pipeline_program.hex"
) (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] pc_out,
    output logic [31:0] instr_out
);

    // =========================================================
    // 1. PIPELINE CONTROL
    // =========================================================

    logic stall;
    logic redirect;
    logic pc_enable;

    logic [31:0] pc;
    logic [31:0] pc_plus4;
    logic [31:0] next_pc;
    logic [31:0] instr;

    logic [31:0] redirect_target;

    assign pc_plus4  = pc + 32'd4;
    assign pc_enable = redirect || !stall;
    assign next_pc  = redirect ? redirect_target : pc_plus4;

    assign pc_out   = pc;
    assign instr_out = instr;


    // =========================================================
    // 2. IF STAGE: INSTRUCTION FETCH
    // =========================================================

    logic [31:0] if_id_pc;
    logic [31:0] if_id_pc_plus4;
    logic [31:0] if_id_instr;

    prog_cntr pc_unit (
        .clk     (clk),
        .rst     (rst),
        .en      (pc_enable),
        .next_pc (next_pc),
        .pc      (pc)
    );

    instr_mem #(
        .DEPTH       (IMEM_DEPTH),
        .PROGRAM_FILE(PROGRAM_FILE)
    ) instruction_memory (
        .addr (pc),
        .instr(instr)
    );

    IF_ID if_id_register (
        .clk         (clk),
        .rst         (rst),
        .stall       (stall),
        .flush       (redirect),

        .pc_in       (pc),
        .pc_plus4_in (pc_plus4),
        .instr_in    (instr),

        .pc_out      (if_id_pc),
        .pc_plus4_out(if_id_pc_plus4),
        .instr_out   (if_id_instr)
    );


    // =========================================================
    // 3. ID STAGE: INSTRUCTION DECODE
    // =========================================================

    logic [6:0] id_opcode;
    logic [4:0] id_rd;
    logic [4:0] id_rs1;
    logic [4:0] id_rs2;
    logic [2:0] id_funct3;
    logic [6:0] id_funct7;

    logic id_reg_write;
    logic id_alu_src;
    logic id_mem_write;
    logic id_mem_read;
    logic [1:0] id_result_src;
    logic [2:0] id_imm_type;
    logic id_branch;
    logic id_jump;
    logic id_jalr;
    logic id_lui;
    logic id_auipc;

    logic [31:0] id_rs1_data;
    logic [31:0] id_rs2_data;
    logic [31:0] id_imm;
    logic [3:0]  id_alu_instr;


    // Register-file raw outputs
    logic [31:0] rf_rs1_data;
    logic [31:0] rf_rs2_data;


    assign id_opcode = if_id_instr[6:0];
    assign id_rd     = if_id_instr[11:7];
    assign id_funct3 = if_id_instr[14:12];
    assign id_rs1    = if_id_instr[19:15];
    assign id_rs2    = if_id_instr[24:20];
    assign id_funct7 = if_id_instr[31:25];


    control_unit control (
        .opcode    (id_opcode),
        .reg_write (id_reg_write),
        .alu_src   (id_alu_src),
        .mem_write (id_mem_write),
        .mem_read  (id_mem_read),
        .result_src(id_result_src),
        .imm_type  (id_imm_type),
        .branch    (id_branch),
        .jump      (id_jump),
        .jalr      (id_jalr),
        .lui       (id_lui),
        .auipc     (id_auipc)
    );


    // =========================================================
    // REGISTER FILE
    // WB-TO-ID WRITE-THROUGH BYPASS
    // =========================================================

    reg_file registers (
        .clk    (clk),
        .rst    (rst),

        .rs1    (id_rs1),
        .rs2    (id_rs2),

        .rd1    (rf_rs1_data),
        .rd2    (rf_rs2_data),

        .rd     (wb_rd),
        .wr_data(wb_data),
        .wr_en  (wb_reg_write)
    );


    // If WB is writing the same register that ID is reading,
    // bypass the newest value directly into ID.

    always_comb begin

        // Source operand 1
        if (wb_reg_write &&
            (wb_rd != 5'd0) &&
            (wb_rd == id_rs1))
            id_rs1_data = wb_data;
        else
            id_rs1_data = rf_rs1_data;


        // Source operand 2
        if (wb_reg_write &&
            (wb_rd != 5'd0) &&
            (wb_rd == id_rs2))
            id_rs2_data = wb_data;
        else
            id_rs2_data = rf_rs2_data;

    end


    imm_generation immediate_generator (
        .instr   (if_id_instr),
        .imm_type(id_imm_type),
        .imm     (id_imm)
    );


    alu_cntrl alu_controller (
        .opcode   (id_opcode),
        .funct3   (id_funct3),
        .funct7   (id_funct7),
        .alu_instr(id_alu_instr)
    );


    // =========================================================
    // 4. ID/EX PIPELINE REGISTER
    // =========================================================

    logic [31:0] ex_pc;
    logic [31:0] ex_pc_plus4;
    logic [31:0] ex_rs1_data;
    logic [31:0] ex_rs2_data;
    logic [31:0] ex_imm;

    logic [4:0] ex_rs1;
    logic [4:0] ex_rs2;
    logic [4:0] ex_rd;
    logic [2:0] ex_funct3;
    logic [3:0] ex_alu_instr;

    logic ex_reg_write;
    logic ex_alu_src;
    logic ex_mem_write;
    logic ex_mem_read;
    logic [1:0] ex_result_src;
    logic ex_branch;
    logic ex_jump;
    logic ex_jalr;
    logic ex_lui;
    logic ex_auipc;


    ID_EX id_ex_register (
        .clk             (clk),
        .rst             (rst),
        .flush            (redirect || stall),

        .pc_in           (if_id_pc),
        .pc_plus4_in     (if_id_pc_plus4),
        .rs1_data_in     (id_rs1_data),
        .rs2_data_in     (id_rs2_data),
        .imm_in          (id_imm),

        .rs1_in          (id_rs1),
        .rs2_in          (id_rs2),
        .rd_in           (id_rd),
        .funct3_in       (id_funct3),
        .alu_instr_in    (id_alu_instr),

        .reg_write_in    (id_reg_write),
        .alu_src_in      (id_alu_src),
        .mem_write_in    (id_mem_write),
        .mem_read_in     (id_mem_read),
        .result_src_in   (id_result_src),
        .branch_in       (id_branch),
        .jump_in         (id_jump),
        .jalr_in         (id_jalr),
        .lui_in          (id_lui),
        .auipc_in        (id_auipc),

        .pc_out          (ex_pc),
        .pc_plus4_out    (ex_pc_plus4),
        .rs1_data_out    (ex_rs1_data),
        .rs2_data_out    (ex_rs2_data),
        .imm_out         (ex_imm),

        .rs1_out         (ex_rs1),
        .rs2_out         (ex_rs2),
        .rd_out          (ex_rd),
        .funct3_out      (ex_funct3),
        .alu_instr_out   (ex_alu_instr),

        .reg_write_out   (ex_reg_write),
        .alu_src_out     (ex_alu_src),
        .mem_write_out   (ex_mem_write),
        .mem_read_out    (ex_mem_read),
        .result_src_out  (ex_result_src),
        .branch_out      (ex_branch),
        .jump_out        (ex_jump),
        .jalr_out        (ex_jalr),
        .lui_out         (ex_lui),
        .auipc_out       (ex_auipc)
    );


    // =========================================================
    // 5. EX STAGE: FORWARDING AND EXECUTION
    // =========================================================

    logic [31:0] mem_pc_plus4;
    logic [31:0] mem_alu_result;
    logic [31:0] mem_rs2_data;
    logic [4:0]  mem_rd;
    logic [2:0]  mem_funct3;

    logic mem_reg_write;
    logic mem_mem_read;
    logic mem_mem_write;
    logic [1:0] mem_result_src;

    logic [31:0] wb_pc_plus4;
    logic [31:0] wb_alu_result;
    logic [31:0] wb_mem_data;
    logic [4:0]  wb_rd;
    logic wb_reg_write;
    logic [1:0] wb_result_src;

    logic [31:0] wb_data;
    logic [31:0] mem_forward_data;

    logic [1:0] forward_a;
    logic [1:0] forward_b;

    logic [31:0] forwarded_rs1;
    logic [31:0] forwarded_rs2;
    logic [31:0] alu_operand2;
    logic [31:0] ex_alu_result;
    logic [31:0] ex_result;

    logic ex_alu_zero;
    logic take_branch;


    // EX/MEM forwarding value
    always_comb begin
        case (mem_result_src)
            2'b10:   mem_forward_data = mem_pc_plus4;
            default:  mem_forward_data = mem_alu_result;
        endcase
    end

    // =========================================================
    // FORWARDING CONTROL
    // Priority:
    //   1. EX/MEM -> EX (most recent producer)
    //   2. MEM/WB -> EX
    //
    // A load in EX/MEM is NOT forwarded from this stage because
    // its loaded data is not ready until MEM/WB. The load-use
    // hazard detector inserts the required stall.
    // =========================================================

    always_comb begin
        // Default: use operands captured in ID/EX.
        forward_a = 2'b00;
        forward_b = 2'b00;

        // EX/MEM -> EX, only if the MEM-stage result is ready.
        if (mem_reg_write &&
            (mem_rd != 5'd0) &&
            (mem_rd == ex_rs1) &&
            (mem_result_src != 2'b01))
            forward_a = 2'b10;
        else if (wb_reg_write &&
                 (wb_rd != 5'd0) &&
                 (wb_rd == ex_rs1))
            forward_a = 2'b01;

        if (mem_reg_write &&
            (mem_rd != 5'd0) &&
            (mem_rd == ex_rs2) &&
            (mem_result_src != 2'b01))
            forward_b = 2'b10;
        else if (wb_reg_write &&
                 (wb_rd != 5'd0) &&
                 (wb_rd == ex_rs2))
            forward_b = 2'b01;
    end

// Forwarding muxes
    always_comb begin

        case (forward_a)
            2'b10:   forwarded_rs1 = mem_forward_data;
            2'b01:   forwarded_rs1 = wb_data;
            default:  forwarded_rs1 = ex_rs1_data;
        endcase

        case (forward_b)
            2'b10:   forwarded_rs2 = mem_forward_data;
            2'b01:   forwarded_rs2 = wb_data;
            default:  forwarded_rs2 = ex_rs2_data;
        endcase

    end


    assign alu_operand2 = ex_alu_src ? ex_imm : forwarded_rs2;


    alu arithmetic_logic_unit (
        .op_1     (forwarded_rs1),
        .op_2     (alu_operand2),
        .alu_instr(ex_alu_instr),
        .result   (ex_alu_result),
        .zero     (ex_alu_zero)
    );


    // LUI and AUIPC result selection
    always_comb begin
        if (ex_lui)
            ex_result = ex_imm;
        else if (ex_auipc)
            ex_result = ex_pc + ex_imm;
        else
            ex_result = ex_alu_result;
    end


    branch_unit branch_checker (
        .rs1_data   (forwarded_rs1),
        .rs2_data   (forwarded_rs2),
        .funct3     (ex_funct3),
        .take_branch(take_branch)
    );


    // Branch/jump target resolution
    always_comb begin

        redirect_target = ex_pc + ex_imm;

        if (ex_jalr)
            redirect_target =
                (forwarded_rs1 + ex_imm) & 32'hFFFFFFFE;

        redirect = ex_jump || ex_jalr || (ex_branch && take_branch);

    end


    // =========================================================
    // 6. EX/MEM PIPELINE REGISTER
    // =========================================================

    EX_MEM ex_mem_register (
        .clk            (clk),
        .rst            (rst),
        .flush           (1'b0),

        .pc_plus4_in    (ex_pc_plus4),
        .alu_result_in  (ex_result),
        .rs2_data_in    (forwarded_rs2),

        .rd_in          (ex_rd),
        .funct3_in      (ex_funct3),

        .reg_write_in   (ex_reg_write),
        .mem_read_in    (ex_mem_read),
        .mem_write_in   (ex_mem_write),
        .result_src_in  (ex_result_src),

        .pc_plus4_out   (mem_pc_plus4),
        .alu_result_out (mem_alu_result),
        .rs2_data_out   (mem_rs2_data),

        .rd_out         (mem_rd),
        .funct3_out     (mem_funct3),

        .reg_write_out  (mem_reg_write),
        .mem_read_out   (mem_mem_read),
        .mem_write_out  (mem_mem_write),
        .result_src_out (mem_result_src)
    );


    // =========================================================
    // 7. MEM STAGE: DATA MEMORY
    // =========================================================

    logic [3:0]  byte_enable;
    logic [31:0] formatted_store_data;
    logic [31:0] raw_mem_read_data;
    logic [31:0] load_data;
    logic        access_valid;


    load_store_unit memory_access_unit (
        .is_load             (mem_mem_read),
        .is_store            (mem_mem_write),
        .funct3              (mem_funct3),
        .byte_offset         (mem_alu_result[1:0]),
        .store_data          (mem_rs2_data),
        .raw_read_data       (raw_mem_read_data),

        .byte_enable         (byte_enable),
        .formatted_store_data(formatted_store_data),
        .load_data           (load_data),
        .access_valid        (access_valid)
    );


    data_mem #(
        .DEPTH(DMEM_DEPTH)
    ) data_memory (
        .clk        (clk),
        .rst        (rst),
        .addr       (mem_alu_result),
        .write_data (formatted_store_data),

        .mem_write  (mem_mem_write && access_valid),
        .mem_read   (mem_mem_read && access_valid),
        .byte_enable(byte_enable),
        .read_data  (raw_mem_read_data)
    );


    // =========================================================
    // 8. MEM/WB PIPELINE REGISTER
    // =========================================================

    MEM_WB mem_wb_register (
        .clk            (clk),
        .rst            (rst),
        .flush           (1'b0),

        .pc_plus4_in    (mem_pc_plus4),
        .alu_result_in  (mem_alu_result),
        .mem_data_in    (load_data),

        .rd_in          (mem_rd),

        .reg_write_in   (mem_reg_write),
        .result_src_in  (mem_result_src),

        .pc_plus4_out   (wb_pc_plus4),
        .alu_result_out (wb_alu_result),
        .mem_data_out   (wb_mem_data),

        .rd_out         (wb_rd),

        .reg_write_out  (wb_reg_write),
        .result_src_out (wb_result_src)
    );


    // =========================================================
    // 9. WB STAGE: WRITE-BACK MULTIPLEXER
    // =========================================================

    always_comb begin
        case (wb_result_src)
            2'b00:   wb_data = wb_alu_result;
            2'b01:   wb_data = wb_mem_data;
            2'b10:   wb_data = wb_pc_plus4;
            default:  wb_data = 32'b0;
        endcase
    end


    // =========================================================
    // 10. LOAD-USE HAZARD DETECTION
    // =========================================================

    hazard_detection_unit hazard_detector (
        .id_ex_mem_read(ex_mem_read),
        .id_ex_rd      (ex_rd),
        .if_id_instr   (if_id_instr),
        .stall         (stall)
    );

endmodule