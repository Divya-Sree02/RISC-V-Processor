 `timescale 1ns / 1ps

module tb_top_5_stage_pipeline;

    logic clk;
    logic rst;

    logic [31:0] pc_out;
    logic [31:0] instr_out;

    integer pass_count;
    integer fail_count;
    integer total_checks;

    integer ex_mem_forward_a_count;
    integer ex_mem_forward_b_count;
    integer wb_forward_a_count;
    integer wb_forward_b_count;
    integer stall_count;
    integer redirect_count;

    logic [255:0] wb_seen;
    logic [31:0] last_monitor_pc;

    top_5_stage_pipeline dut (
        .clk(clk),
        .rst(rst),
        .pc_out(pc_out),
        .instr_out(instr_out)
    );

    always #5 clk = ~clk;

    // Instruction-type monitor: identifies the instruction being fetched.
    always @(posedge clk) begin
        if (rst) begin
            last_monitor_pc <= 32'hFFFFFFFF;
        end
        else if (pc_out != last_monitor_pc) begin
            case (instr_out[6:0])
                7'b0110011:
                    $display("[INSTRUCTION MONITOR] PC=%h | R-TYPE ALU / LOGICAL", pc_out);
                7'b0010011:
                    $display("[INSTRUCTION MONITOR] PC=%h | I-TYPE ALU / IMMEDIATE", pc_out);
                7'b0000011:
                    $display("[INSTRUCTION MONITOR] PC=%h | LOAD INSTRUCTION", pc_out);
                7'b0100011:
                    $display("[INSTRUCTION MONITOR] PC=%h | STORE INSTRUCTION", pc_out);
                7'b1100011:
                    $display("[INSTRUCTION MONITOR] PC=%h | CONDITIONAL BRANCH", pc_out);
                7'b1101111:
                    $display("[INSTRUCTION MONITOR] PC=%h | JAL JUMP", pc_out);
                7'b1100111:
                    $display("[INSTRUCTION MONITOR] PC=%h | JALR JUMP", pc_out);
                7'b0110111:
                    $display("[INSTRUCTION MONITOR] PC=%h | LUI", pc_out);
                7'b0010111:
                    $display("[INSTRUCTION MONITOR] PC=%h | AUIPC", pc_out);
                default:
                    $display("[INSTRUCTION MONITOR] PC=%h | OTHER / NOP", pc_out);
            endcase
            last_monitor_pc <= pc_out;
        end
    end

    // Writeback monitor.
    always @(posedge clk) begin
        if (!rst && dut.wb_reg_write && dut.wb_rd != 0) begin
            if ((dut.wb_pc_plus4 - 32'd4) < 32'd1024)
                wb_seen[(dut.wb_pc_plus4 - 32'd4) >> 2] <= 1'b1;

            $display("[WB] t=%0t | PC=%h | rd=x%0d | data=%h",
                     $time,
                     dut.wb_pc_plus4 - 32'd4,
                     dut.wb_rd,
                     dut.wb_data);
        end
    end

    // Pipeline mechanism monitor.
    always @(posedge clk) begin
        if (!rst) begin
            if (dut.forward_a == 2'b10)
                ex_mem_forward_a_count <= ex_mem_forward_a_count + 1;

            if (dut.forward_b == 2'b10)
                ex_mem_forward_b_count <= ex_mem_forward_b_count + 1;

            if (dut.forward_a == 2'b01)
                wb_forward_a_count <= wb_forward_a_count + 1;

            if (dut.forward_b == 2'b01)
                wb_forward_b_count <= wb_forward_b_count + 1;

            if (dut.stall)
                stall_count <= stall_count + 1;

            if (dut.redirect)
                redirect_count <= redirect_count + 1;
        end
    end

    task automatic check_reg(
        input integer reg_num,
        input logic [31:0] expected,
        input string test_name
    );
        logic [31:0] actual;
        begin
            total_checks = total_checks + 1;
            actual = dut.registers.registers[reg_num];

            if (actual === expected) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0d | %-34s | x%0d = %h",
                         total_checks, test_name, reg_num, actual);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0d | %-34s | x%0d | expected=%h actual=%h",
                         total_checks, test_name, reg_num, expected, actual);
            end
        end
    endtask

    task automatic check_mem(
        input integer mem_index,
        input logic [31:0] expected,
        input string test_name
    );
        logic [31:0] actual;
        begin
            total_checks = total_checks + 1;
            actual = dut.data_memory.mem[mem_index];

            if (actual === expected) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0d | %-34s | MEM[%0d] = %h",
                         total_checks, test_name, mem_index, actual);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0d | %-34s | MEM[%0d] | expected=%h actual=%h",
                         total_checks, test_name, mem_index, expected, actual);
            end
        end
    endtask

    task automatic check_wb_pc(
        input integer pc_value,
        input string test_name
    );
        begin
            total_checks = total_checks + 1;

            if (wb_seen[pc_value >> 2] === 1'b1) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0d | %-34s | PC=%h reached WB",
                         total_checks, test_name, pc_value);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0d | %-34s | PC=%h not observed at WB",
                         total_checks, test_name, pc_value);
            end
        end
    endtask

    task automatic check_mechanism(
        input logic condition,
        input string test_name,
        input integer observed_count
    );
        begin
            total_checks = total_checks + 1;

            if (condition) begin
                pass_count = pass_count + 1;
                $display("[PASS] %0d | %-34s | observed=%0d",
                         total_checks, test_name, observed_count);
            end
            else begin
                fail_count = fail_count + 1;
                $display("[FAIL] %0d | %-34s | observed=%0d",
                         total_checks, test_name, observed_count);
            end
        end
    endtask

    initial begin
        clk = 0;
        rst = 1;

        pass_count = 0;
        fail_count = 0;
        total_checks = 0;

        wb_seen = '0;
        last_monitor_pc = 32'hFFFFFFFF;

        ex_mem_forward_a_count = 0;
        ex_mem_forward_b_count = 0;
        wb_forward_a_count = 0;
        wb_forward_b_count = 0;
        stall_count = 0;
        redirect_count = 0;

        $display("");
        $display("======================================================================");
        $display("             RV32I FIVE-STAGE PIPELINE VERIFICATION");
        $display("======================================================================");
        $display("[INFO] Applying reset...");

        #20;
        rst = 0;

        $display("[INFO] Reset released; program execution started.");
        $display("[INFO] Monitoring instruction types, writeback and pipeline activity.");

        // Allow the 59-word program and the pipeline to complete.
        #900;

        $display("");
        $display("======================================================================");
        $display(" GROUP 1: ARITHMETIC AND LOGICAL INSTRUCTION VERIFICATION");
        $display("======================================================================");

        check_reg(1,  32'h00000005, "ADDI x1 = 5");
        check_reg(2,  32'h0000002A, "JAL target ADDI x2 = 42");
        check_reg(3,  32'h0000000D, "ADD x3 = x1 + x2");
        check_reg(4,  32'h00000014, "ADDI x4 = x3 + 7");
        check_reg(5,  32'h0000000F, "SUB x5 = x4 - x1");
        check_reg(6,  32'h00000000, "AND x6");
        check_reg(7,  32'h0000000D, "OR x7");
        check_reg(8,  32'h000000E0, "JALR base address x8");
        check_reg(9,  32'hFFFFFFF8, "Negative immediate x9");
        check_reg(10, 32'h00000007, "JALR target ADDI x10");

        $display("");
        $display("======================================================================");
        $display(" GROUP 2: SHIFT AND COMPARISON INSTRUCTION VERIFICATION");
        $display("======================================================================");

        check_reg(13, 32'h00000005, "SRL x13");
        check_reg(14, 32'hFFFFFFFF, "SRA x14");
        check_reg(15, 32'h00000001, "SLTI x15");
        check_reg(16, 32'h00000000, "SLTIU x16");
        check_reg(17, 32'h00000001, "SLT x17");
        check_reg(18, 32'h00000000, "SLTU x18");

        $display("");
        $display("======================================================================");
        $display(" GROUP 3: LOAD / STORE AND LOAD-USE HAZARD VERIFICATION");
        $display("======================================================================");

        check_mem(0, 32'h0000000D, "SW x3 -> MEM[0]");
        check_mem(1, 32'h0000000F, "SW x5 -> MEM[1]");
        check_reg(19, 32'h0000000D, "LW x19 from MEM[0]");
        check_reg(20, 32'h0000000F, "LW x20 from MEM[1]");
        check_reg(21, 32'h0000001C, "ADD loaded values");
        check_reg(22, 32'h0000000D, "Load-use LW x22");
        check_reg(23, 32'h0000000E, "Dependent ADDI x23");

        $display("");
        $display("======================================================================");
        $display(" GROUP 4: CONDITIONAL BRANCH INSTRUCTION VERIFICATION");
        $display("======================================================================");

        check_reg(24, 32'h00000001, "BEQ taken result");
        check_reg(25, 32'h00000002, "BNE not-taken result");
        check_reg(26, 32'h00000003, "BLT taken result");
        check_reg(27, 32'h00000004, "BGE taken result");
        check_reg(28, 32'h00000005, "BLTU not-taken path result");
        check_reg(29, 32'h00000006, "BLTU/BGEU sequence result");

        $display("");
        $display("======================================================================");
        $display(" GROUP 5: JUMP, LUI AND AUIPC VERIFICATION");
        $display("======================================================================");

        check_reg(31, 32'h000000C8, "JAL link address");
        check_reg(30, 32'h000000DC, "JALR link address");
        check_reg(11, 32'h12345000, "LUI result");
        check_reg(12, 32'h000000E8, "AUIPC result");

        $display("");
        $display("======================================================================");
        $display(" GROUP 6: WRITEBACK PC OBSERVATION");
        $display("======================================================================");

        check_wb_pc('h00, "WB instruction PC 00");
        check_wb_pc('h04, "WB instruction PC 04");
        check_wb_pc('h08, "WB instruction PC 08");
        check_wb_pc('h0C, "WB instruction PC 0C");
        check_wb_pc('h10, "WB instruction PC 10");
        check_wb_pc('h14, "WB instruction PC 14");
        check_wb_pc('h18, "WB instruction PC 18");
        check_wb_pc('h1C, "WB instruction PC 1C");
        check_wb_pc('h20, "WB instruction PC 20");
        check_wb_pc('h24, "WB instruction PC 24");
        check_wb_pc('h28, "WB instruction PC 28");
        check_wb_pc('h2C, "WB instruction PC 2C");
        check_wb_pc('h30, "WB instruction PC 30");
        check_wb_pc('h34, "WB instruction PC 34");
        check_wb_pc('h38, "WB instruction PC 38");
        check_wb_pc('h3C, "WB instruction PC 3C");
        check_wb_pc('h40, "WB instruction PC 40");
        check_wb_pc('h44, "WB instruction PC 44");
        check_wb_pc('h50, "WB instruction PC 50");
        check_wb_pc('h54, "WB instruction PC 54");
        check_wb_pc('h58, "WB instruction PC 58");
        check_wb_pc('h5C, "WB instruction PC 5C");
        check_wb_pc('h60, "WB instruction PC 60");
        check_wb_pc('h64, "WB instruction PC 64");
        check_wb_pc('h70, "WB instruction PC 70");
        check_wb_pc('h74, "WB instruction PC 74");
        check_wb_pc('h7C, "WB instruction PC 7C");
        check_wb_pc('h84, "WB instruction PC 84");
        check_wb_pc('h90, "WB instruction PC 90");
        check_wb_pc('h94, "WB instruction PC 94");
        check_wb_pc('hA0, "WB instruction PC A0");
        check_wb_pc('hA4, "WB instruction PC A4");
        check_wb_pc('hAC, "WB instruction PC AC");
        check_wb_pc('hB4, "WB instruction PC B4");
        check_wb_pc('hC0, "WB instruction PC C0");
        check_wb_pc('hC4, "WB instruction PC C4");
        check_wb_pc('hCC, "WB instruction PC CC");
        check_wb_pc('hD0, "WB instruction PC D0");
        check_wb_pc('hD4, "WB instruction PC D4");
        check_wb_pc('hD8, "WB instruction PC D8");
        check_wb_pc('hE0, "WB instruction PC E0");
        check_wb_pc('hE4, "WB instruction PC E4");
        check_wb_pc('hE8, "WB instruction PC E8");

        $display("");
        $display("======================================================================");
        $display(" GROUP 7: PIPELINE FORWARDING, STALL AND REDIRECT VERIFICATION");
        $display("======================================================================");

        check_mechanism(ex_mem_forward_a_count > 0,
                        "EX/MEM -> EX operand A forwarding",
                        ex_mem_forward_a_count);

        check_mechanism(ex_mem_forward_b_count > 0,
                        "EX/MEM -> EX operand B forwarding",
                        ex_mem_forward_b_count);

        check_mechanism(wb_forward_a_count > 0,
                        "MEM/WB -> EX operand A forwarding",
                        wb_forward_a_count);

        check_mechanism(wb_forward_b_count > 0,
                        "MEM/WB -> EX operand B forwarding",
                        wb_forward_b_count);

        check_mechanism(stall_count > 0,
                        "Load-use pipeline stall",
                        stall_count);

        check_mechanism(redirect_count > 0,
                        "Branch / jump control redirect",
                        redirect_count);

        $display("");
        $display("======================================================================");
        $display(" GROUP 8: REGISTER ZERO PROTECTION");
        $display("======================================================================");

        check_reg(0, 32'h00000000, "x0 remains constant zero");

        $display("");
        $display("======================================================================");
        $display("                         TEST SUMMARY");
        $display("======================================================================");
        $display("Total checks : %0d", total_checks);
        $display("Passed       : %0d", pass_count);
        $display("Failed       : %0d", fail_count);

        if (fail_count == 0)
            $display("RESULT: ALL CHECKS PASSED");
        else
            $display("RESULT: VERIFICATION FAILED");

        $display("======================================================================");
        $finish;
    end

endmodule