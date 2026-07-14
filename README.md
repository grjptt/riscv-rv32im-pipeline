# RV32IM 5-Stage Pipelined CPU (Verilog)

A synthesizable RV32IM RISC-V CPU written in Verilog, built from scratch as a learning project and eventual FPGA target. This repo covers the base pipeline: full RV32I integer ISA, the RV32M multiply/divide extension, hazard handling (forwarding + stalling), and behavioral verification with vivado.



---

## Status

- [x] 5-stage pipeline (IF / ID / EX / MEM / WB)
- [x] Full RV32I base ISA
- [x] RV32M (MUL/MULH/MULHSU/MULHU, DIV/DIVU/REM/REMU)
- [x] Full forwarding (EX/MEM + MEM/WB → EX)
- [x] Load-use hazard stall
- [x] Multi-cycle divide stall (32-cycle restoring divider)
- [x] Branch/jump hazard handling (resolved in EX, 2-cycle flush)
- [x] Behavioral simulation passing on two directed test programs
- [ ] AXI4-Lite memory interface + BRAM (separate repo)
- [ ] CSR file / exception & interrupt handling
- [ ] FPGA synthesis + hardware bring-up

## Architecture

Classic 5-stage in-order pipeline:

```
   IF ----> ID ----> EX ----> MEM ----> WB
 [pc_reg] [reg_file] [ALU]  [data_mem] [writeback mux]
 [instr_  [control_  [mul-  
  mem]     unit]      div_
          [imm_gen]   unit]
          [hazard_
           unit]
```

- **Branches/jumps resolve in EX** — a taken branch flushes IF/ID and ID/EX (2-cycle penalty).
- **Forwarding** covers every back-to-back ALU RAW hazard via EX/MEM and MEM/WB latches. The only case forwarding can't fix is load-use, which gets a 1-cycle stall from `hazard_unit`.
- **RV32M** is handled by a dedicated `muldiv_unit`: multiply is single-cycle combinational (maps to a DSP block on FPGA), divide is a 32-cycle restoring divider. `busy` is asserted **combinationally** on `start` (not registered) — this was a deliberate fix, since a one-cycle-late busy signal lets the dividing instruction slip out of EX before the stall takes effect.

## Repo layout

```
.
├── rtl/                  # all synthesizable Verilog
│   ├── cpu_top.v
│   ├── cpu_defines.vh
│   ├── pc_reg.v
│   ├── instr_mem.v
│   ├── if_id_reg.v
│   ├── control_unit.v
│   ├── imm_gen.v
│   ├── reg_file.v
│   ├── hazard_unit.v
│   ├── forwarding_unit.v
│   ├── id_ex_reg.v
│   ├── alu.v
│   ├── branch_unit.v
│   ├── muldiv_unit.v
│   ├── multiplier.v
│   ├── divider.v
│   ├── ex_mem_reg.v
│   ├── data_mem.v
│   └── mem_wb_reg.v
├── tb/                   # testbenches
│   ├── tb_cpu.v
│   └── tb_cpu2.v
├── sw/                   # test programs (machine code, one instr/line)
│   ├── test.hex
│   └── test2.hex
└── README.md
```

## Module reference

| Module              | Role                                                                 |
|---------------------|-----------------------------------------------------------------------|
| `cpu_top.v`          | Top-level integration — wires up all pipeline stages                 |
| `pc_reg.v`           | Program counter register, gated by `pc_write`                        |
| `instr_mem.v`        | Instruction memory (loaded from a `.hex` file)                       |
| `if_id_reg.v`        | IF/ID pipeline register (stall/flush capable)                        |
| `control_unit.v`     | Main decoder — full RV32I + RV32M                                    |
| `imm_gen.v`          | Immediate generator (I/S/B/U/J formats)                              |
| `reg_file.v`         | 32×32 register file, write-before-read                               |
| `hazard_unit.v`      | Detects load-use, divide-busy, and control hazards; drives stall/flush |
| `forwarding_unit.v`  | EX-stage operand forwarding from EX/MEM and MEM/WB                   |
| `id_ex_reg.v`        | ID/EX pipeline register                                              |
| `alu.v`              | Arithmetic/logic unit                                                |
| `branch_unit.v`      | Branch condition evaluation (BEQ/BNE/BLT/BGE/BLTU/BGEU)               |
| `muldiv_unit.v`      | RV32M wrapper — selects multiplier or divider, exposes `busy`        |
| `multiplier.v`       | Single-cycle combinational multiply (MUL/MULH/MULHSU/MULHU)          |
| `divider.v`          | 32-cycle restoring divider (DIV/DIVU/REM/REMU), spec-correct edge cases |
| `ex_mem_reg.v`       | EX/MEM pipeline register                                             |
| `data_mem.v`         | Data memory, byte/half/word access                                   |
| `mem_wb_reg.v`       | MEM/WB pipeline register                                             |

## Instruction set coverage

- **RV32I**: all arithmetic/logic (R-type, I-type), loads/stores (LB/LH/LW/LBU/LHU, SB/SH/SW), branches (BEQ/BNE/BLT/BGE/BLTU/BGEU), JAL/JALR, LUI/AUIPC.
- **RV32M**: MUL, MULH, MULHSU, MULHU, DIV, DIVU, REM, REMU — including divide-by-zero and signed-overflow edge cases per the RISC-V spec (e.g. `DIV` by zero returns `-1`, `REMU` by zero returns the dividend).


## Simulation


- `test.hex` / `tb_cpu.v` — ALU forwarding (EX/MEM and MEM/WB paths), MUL/DIV/REM, load-use stall, branch taken/not-taken, JAL, divide-by-zero edge cases, LUI/AUIPC.
- `test2.hex` / `tb_cpu2.v` — negative-operand DIV/REM, DIVU bit-pattern check, back-to-back forwarding through divide results, BNE/BEQ, signed MUL/MULH.




## License

MIT — see `LICENSE`.
