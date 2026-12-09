# 16-bit Multicycle RISC Processor (VHDL)

A 16-bit multicycle RISC processor written in VHDL, simulated and implemented in Vivado 2024.2, and run on the original Digilent Zybo (Zynq-7000, xc7z010clg400-1).

ENGIN 341 final project, UMass Boston, Fall 2026.
Team: Shaliah Fricas, Valeria Lindado, Jason Lu.

## Design at a glance

- 16-bit words and instructions, 8 general registers (R0 always reads 0)
- Byte-addressed memory, so the PC goes up by 2 per instruction
- Separate 128 × 16 program and data memories (combinational read, write on the rising clock edge)
- Multicycle control unit (state machine): FETCH → DECODE → EXECUTE → MEMORY / WRITE BACK
- Asynchronous reset and a clock enable for single-stepping on the board

### Instruction formats

| Format | Bits [15:12] | [11:9] | [8:6] | [5:3] | [2:0] |
| --- | --- | --- | --- | --- | --- |
| R | opcode | rs | rt | rd | funct |
| I | opcode | rs | rt | imm6 | |
| J | opcode | offset12 | | | |

### Instruction set

| Opcode | Instruction | Notes |
| --- | --- | --- |
| 0000 | R-type | funct: ADD 000, SUB 001, AND 010, OR 011, SLL 100, SRL 101, SLT 110, **XOR 111** |
| 0001 | ADDI | sign-extended immediate |
| 0010 | ANDI | zero-extended immediate |
| 0011 | LW | |
| 0100 | SW | |
| 0101 | J | PC-relative 12-bit offset |
| 0110 | BEQ | target = PC + 2 + 2 × offset |
| 0111 | HALT | holds until reset |
| **1000** | **SRA** | R-format, arithmetic shift right by 1 |
| **1001** | **ORI** | zero-extended immediate |

Extension instructions: **ORI** (Valeria Lindado), **SRA** (Shaliah Fricas), **XOR** (Jason Lu).

### Cycles per instruction

| Instruction | States | Cycles |
| --- | --- | --- |
| R-type, SRA | S0 FETCH, S1 DECODE, S2 EX_R, S4 WB_R | 4 |
| ADDI, ANDI, ORI | S0, S1, S3 EX_I, S5 WB_I | 4 |
| SW | S0, S1, S3, S8 MEM_WR | 4 |
| LW | S0, S1, S3, S6 MEM_RD, S7 WB_MEM | 5 |
| BEQ, J | S0, S1, S9 BR or S10 JMP | 3 |
| HALT | S0, S1, S12 HALT | 2, then holds |

## Results

All testbenches pass in behavioral simulation.

| Program | What it does | Final data memory | Cycles (predicted = measured) |
| --- | --- | --- | --- |
| 1 | arithmetic, logic, shifts, LW/SW | 5, 12, 17, 13, 4, 9, 16, 7 | 88 |
| 2 | Fibonacci loop, then 13 × 11 by shift-and-add | 8, 0, 1, 1, 2, 3, 5, 8, 13, 143 | 369 |
| 3 | ORI test | 12 words checked | 110 |
| 4 | SRA test | 65532, 32764, 6, 65535, 65534 | 54 |
| 5 | XOR test | 9, 0, 5, 15, 65523 | 58 |

### Implementation (routed `board_top`, Program 2, 8 ns constraint)

- WNS = 1.064 ns, hold slack = 0.088 ns, all constraints met
- F_max = 1 / (8.000 − 1.064) ns = 1 / 6.936 ns ≈ **144.2 MHz**
- Program 2 at F_max: 369 × 6.936 ns ≈ 2.56 µs
- Resources: 377 LUTs (64 as distributed RAM), 360 flip-flops, 0 block RAM, 0 DSP, 21 I/O

Full reports are in [`reports/`](reports), and the results write-up is in [`docs/`](docs).

## Board I/O (Zybo)

| Control | Function |
| --- | --- |
| BTN0 | reset |
| BTN1 | single step (one clock per press, when SW3 is off) |
| BTN2 | memory viewer bank: words 0–7 or 8–15 |
| BTN3 | hold to show the high byte |
| SW3 | run mode (free-running at a slow clock) |
| SW2–SW0 | memory word select |
| LED0 / LED1 / LED2 / LED3 | HALT / run mode / bank / in FETCH |
| PmodSSD on JB + JC | selected memory byte in hex |

## Repository layout

```
design/        processor and board wrapper VHDL
sim/           unit testbenches and the program testbench (tb_program, generic PROGRAM)
review/        program and review testbenches (ORI, SRA, XOR, control, fetch)
constraints/   zybo_cpu.xdc
reports/       Vivado timing and utilization reports
docs/          results write-up and program listings
videos/        simulation recordings of Programs 1 and 2
create_team_project.tcl   rebuilds the Vivado project
```

## How to build

1. Open Vivado 2024.2 and go to the Tcl Console.
2. `cd` into this folder, then run `source create_team_project.tcl`.
3. **Simulate:** set `tb_program` as the simulation top. Choose the program with
   `set_property generic {PROGRAM=2} [get_filesets sim_1]`, then run the behavioral simulation.
4. **Board:** set `board_top` as the design top, then run Generate Bitstream and program the Zybo.
