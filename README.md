 # RV32I 5-Stage Pipelined Processor

A 32-bit RISC-V processor implementation using **SystemVerilog**, designed with a five-stage pipelined architecture and simulated using **Xilinx Vivado 2022.2**.

## Project Overview

This project implements a five-stage pipelined RISC-V processor based on the RV32I instruction-set architecture.

The processor divides instruction execution into five stages:

1. **Instruction Fetch (IF)** – Fetches instructions from instruction memory using the program counter.
2. **Instruction Decode (ID)** – Decodes instructions, generates control signals, reads registers and generates immediate values.
3. **Execute (EX)** – Performs arithmetic and logical operations, evaluates branches and calculates target addresses.
4. **Memory Access (MEM)** – Performs load and store operations using data memory.
5. **Write Back (WB)** – Writes execution or memory results back into the register file.

## Architecture

```text
          ┌──────────────────┐
          │ Instruction Fetch│
          │       (IF)       │
          └────────┬─────────┘
                   │
              ┌────▼────┐
              │ IF / ID │
              └────┬────┘
                   │
          ┌────────▼─────────┐
          │ Instruction      │
          │ Decode (ID)      │
          │ Register File    │
          │ Control Unit     │
          │ Immediate Gen.   │
          └────────┬─────────┘
                   │
              ┌────▼────┐
              │ ID / EX │
              └────┬────┘
                   │
          ┌────────▼─────────┐
          │ Execute (EX)     │
          │ ALU              │
          │ Branch Unit      │
          └────────┬─────────┘
                   │
              ┌────▼────┐
              │ EX / MEM│
              └────┬────┘
                   │
          ┌────────▼─────────┐
          │ Memory Access    │
          │      (MEM)       │
          │ Data Memory      │
          └────────┬─────────┘
                   │
              ┌────▼────┐
              │ MEM / WB│
              └────┬────┘
                   │
          ┌────────▼─────────┐
          │ Write Back (WB)  │
          │ Register File    │
          └──────────────────┘
```

## Features

- 32-bit RISC-V datapath.
- Five-stage pipelined architecture.
- Separate instruction and data memories.
- Register file with 32 registers.
- Arithmetic and logical operations.
- Immediate generation for supported instruction formats.
- Branch condition evaluation.
- Jump and jump-register support.
- Load and store operations with byte and halfword handling.
- Data forwarding from pipeline stages.
- Hazard detection and load-use stall handling.
- Pipeline flushing and control-flow redirection.
- Write-back bypassing to the decode stage.

## Supported Instruction Operations

The RTL implements the following instruction groups and operations:

| Category | Instructions |
|---|---|
| Arithmetic | ADD, SUB, ADDI |
| Logical | AND, OR, XOR, ANDI, ORI, XORI |
| Shift | SLL, SRL, SRA, SLLI, SRLI, SRAI |
| Comparison | SLT, SLTU, SLTI, SLTIU |
| Load | LB, LH, LW, LBU, LHU |
| Store | SB, SH, SW |
| Branch | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| Jump | JAL, JALR |
| Upper immediate | LUI, AUIPC |

## Project Structure

```text
RISCV-32I-5-Stage-Pipelined-Processor/
│
├── top_5_stage_pipeline.sv
│
├── prog_cntr.sv
├── instr_mem.sv
├── IF_ID.sv
├── control_unit.sv
├── reg_file.sv
├── imm_generation.sv
├── alu_cntrl.sv
├── ID_EX.sv
├── alu.sv
├── branch_unit.sv
├── EX_MEM.sv
├── load_store_unit.sv
├── data_mem.sv
├── MEM_WB.sv
├── hazard_detection_unit.sv
├── forwarding_unit.sv
│
├── pipeline_program.hex
├── tb_top_5_stage_pipeline.sv
│
└── README.md
```

## Module Description

| Module | Description |
|---|---|
| `top_5_stage_pipeline.sv` | Integrates the complete five-stage processor |
| `prog_cntr.sv` | Program counter and next-PC control |
| `instr_mem.sv` | Instruction memory and program loading |
| `IF_ID.sv` | Instruction Fetch/Decode pipeline register |
| `control_unit.sv` | Generates instruction control signals |
| `reg_file.sv` | 32-register register file |
| `imm_generation.sv` | Generates immediate values |
| `alu_cntrl.sv` | Selects ALU operations |
| `ID_EX.sv` | Instruction Decode/Execute pipeline register |
| `alu.sv` | Arithmetic and logical operations |
| `branch_unit.sv` | Evaluates branch conditions |
| `EX_MEM.sv` | Execute/Memory pipeline register |
| `load_store_unit.sv` | Handles load/store data formatting and byte enables |
| `data_mem.sv` | Data memory |
| `MEM_WB.sv` | Memory/Write Back pipeline register |
| `hazard_detection_unit.sv` | Detects pipeline data hazards |
| `forwarding_unit.sv` | Selects forwarded operands |

## Simulation and Verification

The project includes a SystemVerilog testbench:

`tb_top_5_stage_pipeline.sv`

The testbench uses the program stored in `pipeline_program.hex`, which contains **59 instruction words**.

The verification environment checks the following:

1. Arithmetic and logical operations.
2. Shift and comparison operations.
3. Load and store operations.
4. Load-use hazard handling.
5. Conditional branch operations.
6. JAL and JALR operations.
7. LUI and AUIPC operations.
8. Write-back instruction PC observation.
9. EX/MEM and MEM/WB forwarding.
10. Pipeline stalls and control-flow redirects.
11. Protection of register x0.

**Verification:** The testbench is structured to perform 83 checks. A previous simulation run reported 83 passed and 0 failed; rerun the simulation after any modifications to confirm the result.

## Tools Used

- **HDL:** SystemVerilog
- **Simulation and design environment:** Xilinx Vivado 2022.2
- **Instruction architecture:** RISC-V RV32I
- **Program format:** HEX

## Learning Outcomes

This project demonstrates the design and integration of a pipelined processor, including:

- Instruction execution across multiple pipeline stages.
- Pipeline register design.
- Control signal generation.
- Data hazard detection and forwarding.
- Branch and jump handling.
- Memory interfacing.
- Functional verification using a SystemVerilog testbench.

## Author
 POTHUGANTI DIVYA SREE
 NIT ROURKELA
 
