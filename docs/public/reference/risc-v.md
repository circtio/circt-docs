---
title: "RISC-V RV32 cores, devices and operating system boot"
tags:
  - reference
  - riscv
  - ruby
---

The RV32 example has two processor implementations. [CPU](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/cpu.rb) resolves one instruction in a single datapath. [Pipeline::CPU](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/cpu.rb) separates the work into five stages. Both expose instruction and data ports, translation lookups, interrupt inputs and register probes. A runner connects those ports to RAM, a serial console, interrupt controllers and a block device.

Use the [system guide](../showcase/risc-v-rv32i.md) for interactive branch and forwarding probes, the [implementation book](https://circt.io/blog/series/risc-v/) for a program trace, or [run the same echo loop on both cores](#compare-the-cores-with-a-uart-program). The [guest loader](#guest-images-and-entry-points) uses the same device addresses for xv6 and Linux.

## Processor interface

Load `circt/examples/riscv` for the Ruby hardware blocks and assembler under `CIRCT::Examples::RISCV`. Values are 32 bits unless the table gives a different width. Addresses count bytes. The instruction and data ports have independent addresses and no response-ready handshake.

| Pins | Direction | Contract |
| --- | --- | --- |
| `clk`, `rst` | In, 1 each | Rising clock edge, active-high reset |
| `irq_software`, `irq_timer`, `irq_external` | In, 1 each | Interrupt levels supplied by the platform |
| `inst_addr`, `inst_data` | Out, in | Fetch address and little-endian instruction window starting at that byte |
| `data_addr`, `data_wdata` | Out | Byte address and write value |
| `data_rdata` | In | Load or atomic read value |
| `data_re`, `data_we` | Out, 1 each | Read and write enables. A read-modify-write operation can use both |
| `data_funct3` | Out, 3 | Width and signedness of the transfer |
| `inst_ptw_addr1`, `inst_ptw_addr0` | Out | Instruction page table entry addresses at levels 1 and 0 |
| `inst_ptw_pte1`, `inst_ptw_pte0` | In | Corresponding 32-bit PTE values |
| `data_ptw_addr1`, `data_ptw_addr0`, `data_ptw_pte1`, `data_ptw_pte0` | Out, out, in, in | Independent walk ports for loads, stores and atomics |
| `debug_pc`, `debug_inst` | Out | Fetch PC and current instruction, with stage semantics below |
| `debug_x1`, `debug_x2`, `debug_x10`, `debug_x11` | Out | Return address, stack pointer, a0 and a1 |
| `debug_reg_addr`, `debug_reg_data` | In, 5 and out, 32 | Select and inspect an integer register |

When supplying memory yourself, settle the address paths during the low phase. Return any page-table words before using the resulting physical address. Drive the instruction and read data and settle again. Capture writes from that transfer at the rising edge. Sampling only after the edge can pair the new PC with the previous transfer.

### Memory width and byte order

| `funct3` | Load | Store | Host operation |
| --- | --- | --- | --- |
| `000` | LB | SB | Sign-extend one byte on load, write low byte on store |
| `001` | LH | SH | Sign-extend two bytes, write low halfword |
| `010` | LW | SW | Four bytes in ascending order of significance |
| `100` | LBU | — | Zero-extend one byte |
| `101` | LHU | — | Zero-extend two bytes |

The standalone [Memory](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/memory.rb) defaults to 64 KiB. It masks every address with `size − 1`. Choose a power of two and account for aliasing when testing high physical addresses. Above 1 MiB it defaults to sparse storage. A sparse `size: 1 << 32` keeps address zero and `0x80000000` distinct. `load_program` consumes 32-bit words. `read_word` and `write_word` access four consecutive bytes. The OS runners have separate memory policies and default to 128 MiB.

## Single-cycle datapath

1. The [program counter](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/program_counter.rb) resets to zero unless the runner supplies an entry point. Translation produces `inst_addr`. The [compressed decoder](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/compressed_decoder.rb) returns a canonical 32-bit instruction and a step of two or four bytes.
2. The [decoder](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/decoder.rb) extracts the opcode, function bits and register indices, then selects operand, writeback, memory and next-PC behavior. [ImmGen](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/imm_gen.rb) reconstructs the immediate. The [integer register file](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/register_file.rb) reads operands and ignores writes to x0.
3. The [ALU](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/alu.rb) handles arithmetic, comparisons, shifts and effective address calculation. [BranchCond](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/branch_cond.rb) evaluates the branch function on the two register values. Compare [BLT with BLTU](../showcase/risc-v-rv32i.md#signed-and-unsigned-branches) when a high bit changes the outcome.
4. A load or store passes through translation and permission checks. The [output logic](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/cpu.rb#L1814-L1827) suppresses a faulting access. An address without a transfer enable is insufficient evidence of a device transaction.
5. Writeback selects the ALU result, memory value, link address, old CSR or extension result. Control flow selects fall-through, target, trap or return. `debug_pc` and `debug_inst` describe the PC and expanded instruction in this datapath. The byte sequence in instruction memory can differ from `debug_inst` for a compressed instruction.

## Five-stage pipeline

The pipeline shares decoding and execution blocks but retains intermediate values across clocks. Its [instance list](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/cpu.rb#L396-L419) includes explicit stage registers, forwarding and hazard units.

| Stage | Work | State captured at the boundary |
| --- | --- | --- |
| IF | Translate PC, fetch, expand and calculate fall-through | [IF/ID](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/if_id_reg.rb) retains PC, next sequential PC, instruction and fetch fault |
| ID | Decode, read operands and form immediate | [ID/EX](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/id_ex_reg.rb) retains register addresses, values, immediate, function fields and control |
| EX | Forward operands, compute ALU result, evaluate branch or jump, process trap and address checks | [EX/MEM](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/ex_mem_reg.rb) carries the result, memory operation, store data and destination |
| MEM | Drive data port and select returned load or atomic value | [MEM/WB](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/mem_wb_reg.rb) carries the result and register-write selection |
| WB | Commit the destination unless x0 | The register file can bypass a concurrent write into a decode read |

### Forwarding, stalls and redirects

[ForwardingUnit](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/forwarding_unit.rb) selects each EX operand independently. Selector 0 uses the captured register value, 1 selects EX/MEM and 2 selects MEM/WB. A matching, nonzero EX/MEM destination with write enabled wins over an older MEM/WB value. See the [forwarding probe](../showcase/risc-v-rv32i.md#forwarding-priority-for-consecutive-writes).

[HazardUnit](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/hazard_unit.rb) compares the EX load destination against both nonzero ID source fields. A match holds PC and IF/ID and flushes ID/EX, inserting a bubble. A redirect clears the stall and flushes both younger stages. This priority prevents a dependent instruction on the abandoned path from blocking a trap or branch target.

The [pipeline debug outputs](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/cpu.rb#L2563-L2568) pair the **fetch PC** with the **decode instruction**. Record `id_pc` beside `id_inst` if you need an instruction address. For a cross-core comparison use a completed store, UART byte or committed register value. Equal clock counts can correspond to different program positions.

## Instruction encodings

In a 32-bit instruction, bits 6–0 select the opcode. For fields present in the selected format, `rd` occupies bits 11–7, `funct3` 14–12, `rs1` 19–15, `rs2` 24–20 and `funct7` 31–25. The table lists the remaining encoded fields from high bit to low bit.

| Format | Bits 31–7 in order | Interpretation |
| --- | --- | --- |
| R | funct7, rs2, rs1, funct3, rd | Two register operands |
| I | imm[11:0], rs1, funct3, rd | Signed 12-bit constant, load displacement, shift or system field |
| S | imm[11:5], rs2, rs1, funct3, imm[4:0] | Signed store displacement |
| B | imm[12], imm[10:5], rs2, rs1, funct3, imm[4:1], imm[11] | Signed PC-relative byte displacement with implicit low zero |
| U | imm[31:12], rd | Upper 20 bits followed by twelve zero bits |
| J | imm[20], imm[10:1], imm[11], imm[19:12], rd | Signed jump displacement with implicit low zero |

| Opcode | Base operations |
| --- | --- |
| `0x33` | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND and register extensions |
| `0x13` | ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI |
| `0x37`, `0x17` | LUI writes the upper immediate, AUIPC adds it to PC |
| `0x03`, `0x23` | Integer loads and stores, width selected by `funct3` |
| `0x63` | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| `0x6F`, `0x67` | JAL and JALR save fall-through and redirect. JALR clears target bit 0 |
| `0x0F`, `0x73` | Fences, CSR access, environment calls, trap returns and related system operations |

The [assembler](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/utilities/assembler.rb) takes byte displacements for branches and jumps. `lui(rd, imm)` takes the 20-bit field, so `lui(11, 0x10000)` places `0x10000000` in x11. Loads take `(rd, rs1, offset)`, stores `(rs2, rs1, offset)`. The byte store `sb(10, 11, 0)` encodes as `0x00A58023`.

### Compressed instructions

Supported expansions include C.ADDI4SPN, ADDI, NOP, LI, LUI, ADDI16SP, LW, SW, SLLI, SRLI, SRAI, ANDI, SUB, XOR, OR, AND, J, JAL, BEQZ, BNEZ, MV, ADD, JR, JALR, LWSP, SWSP and EBREAK in their compressed forms. The decoder uses an illegal SYSTEM encoding for unsupported compressed cases. See the [mixed-width regression](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/rv32c_extension_spec.rb).

Compressed assembler helpers return a value and width pair. `pack_mixed` returns packed **words**. This test fetches a 32-bit ADDI at byte offset 2, straddling two packed words. The extra two zero bytes allow a full four-byte window for the final C.NOP.

```ruby
require 'circt/examples/riscv'

rv = CIRCT::Examples::RISCV
a = rv::Assembler
code = [a.c_li(10, 7), a.addi(10, 10, 1), a.c_nop]
image = a.pack_mixed(code).pack('V*') + "\x00\x00".b
decoder = rv::CompressedDecoder.new('expand')
pc = 0
[a.addi(10, 0, 7), a.addi(10, 10, 1), a.nop].each do |expected|
  decoder.set_input(:inst_word, image.byteslice(pc, 4).unpack1('V'))
  decoder.propagate
  actual = decoder.get_output(:inst_out)
  p [pc, actual, expected]
  raise 'expansion' unless actual == expected
  pc += decoder.get_output(:pc_step)
end
raise 'length' unless pc == 8
```

## Extension coverage

The advertised `misa` value and the assembler's encoding methods describe different parts of the system. Check the operation and result path in the selected core before relying on a complete extension.

| Family | Implemented or tested behavior |
| --- | --- |
| M | MUL, MULH, MULHSU, MULHU, DIV, DIVU, REM, REMU. Division by zero returns all ones as quotient and the dividend as remainder. Signed minimum divided by −1 returns signed minimum and zero remainder |
| [A](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/atomic_extension_spec.rb) | LR.W reserves a word, SC.W returns zero on success and a nonzero status on failure. AMOSWAP, ADD, XOR, AND, OR, MIN, MAX, MINU and MAXU word forms return the old word |
| [Zacas](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/zacas_extension_spec.rb) | AMOCAS.W compares memory against the pre-write destination value, conditionally stores rs2 and returns the old word |
| [Zawrs](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/zawrs_extension_spec.rb) | WRS.NTO and WRS.STO are accepted system encodings. The tests check instruction acceptance without a timing guarantee for waits |
| Zba, Zbb | SH1ADD, SH2ADD, SH3ADD, ANDN, ORN, XNOR, MIN, MAX, MINU and MAXU |
| Zbkb, Zbc | PACK, PACKH and carry-less multiply variants CLMUL, CLMULH and CLMULR |
| Zicsr, Zifencei | CSRRW, CSRRS, CSRRC and immediate forms, plus FENCE.I |
| [Cache operations](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/zicbo_extension_spec.rb) | Zicbop, Zicbom and Zicboz encodings act as no-ops in this model. In particular, a CBO.ZERO test cannot assume memory is cleared |

### Floating-point and vector state

[FPRegisterFile](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/fp_register_file.rb) and the [floating-point tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/rv32f_extension_spec.rb) cover word transfers, integer/FP bit moves, FCSR, sign injection, classification, comparisons, min/max and selected conversions between signed or unsigned words, single and double precision. The tests also exercise double-precision arithmetic, square root and multiply-add encodings. The [arithmetic implementation](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/cpu.rb#L1040-L1101) uses 32-bit integer intermediates for these operations. Treat fractional results, fused rounding and IEEE exception behavior as outside that evidence.

The [vector datapath](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/cpu.rb#L1149-L1239) uses 128-bit vector registers, 32-bit elements, LMUL 1 and up to four active lanes. The [vector CSR file](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/vector_csr_file.rb) retains `vl` and `vtype`. The [tested instructions](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/rvv_extension_spec.rb) include VSETVLI, VMV.V.X, VMV.S.X, VMV.X.S, VADD.VV and VADD.VX. Use unmasked operations in this profile.

## Privilege, CSR state and traps

The [privilege register](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/priv_mode_reg.rb) distinguishes machine (M), supervisor (S) and user (U) execution. The [CSR file](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/csr_file.rb) has a 12-bit address space. Status, trap state and pending interrupts interact with the [core's system logic](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/cpu.rb#L1440-L1593).

| Purpose | Machine CSR | Supervisor CSR |
| --- | --- | --- |
| Status | `mstatus 0x300` | `sstatus 0x100` |
| Enable and pending bits | `mie 0x304`, `mip 0x344` | `sie 0x104`, `sip 0x144` |
| Trap target | `mtvec 0x305` | `stvec 0x105` |
| Return PC | `mepc 0x341` | `sepc 0x141` |
| Cause and value | `mcause 0x342`, `mtval 0x343` | `scause 0x142`, `stval 0x143` |
| Delegation and translation | `medeleg 0x302`, `mideleg 0x303` | `satp 0x180` |

The read-only `misa` value is `0x40341125`. The compatibility values of `mvendorid`, `marchid`, `mimpid` and `mhartid` are zero. The low words of `cycle` and `time` are `0xC00` and `0xC01`, their high words `0xC80` and `0xC81`. Both advance with simulated clocks. CSR instructions return the old value. A zero source register or zero immediate suppresses the write for set and clear operations.

Trap entry saves the faulting PC, cause, trap value and privilege/enable state before redirecting to the selected vector. MRET and SRET restore the return state. Inspect the return PC before resuming. A handler can retry a page fault after repairing the mapping. An ECALL handler normally advances the saved PC past the call.

| Cause | Interpretation |
| --- | --- |
| 2, 3 | Illegal SYSTEM encoding or breakpoint |
| 8, 9, 11 | Environment call from U, S or M |
| 12, 13, 15 | Instruction, load or store page fault. Trap value holds the failing virtual address |
| Bit 31 set | Interrupt. Low cause numbers 1/3 identify supervisor/machine software, 5/7 timer, 9/11 external |

An asserted timer input sets both supervisor and machine timer pending bits. Software input sets bit 3, the stored supervisor software request contributes bit 1 and the external input contributes bit 9. Delegation and enable filtering determine delivery. Start with the pending bits, then check masks, privilege and the selected trap vector. The [privilege tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/linux_privilege_boot_spec.rb) exercise return and delegation.

## Sv32 translation

Outside M-mode, `satp` bit 31 enables the [two-level walk](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/cpu.rb#L1305-L1439). The implementation uses a 32-bit physical address and the low 20 bits of the root page number. The virtual address splits into VPN1 (31–22), VPN0 (21–12) and offset (11–0).

1. A lookup probes the instruction or data translation cache using the virtual page number and root page number.
2. On a miss, read a word at `(root << 12) + 4 × VPN1`. A valid entry with R or X set is a leaf. A first-level leaf maps a 4 MiB region, reusing VPN0 in the resulting address.
3. Otherwise a valid pointer supplies the level-0 page number from PTE bits 29–10. Read a word at `(page << 12) + 4 × VPN0`. A valid leaf maps a 4 KiB page.
4. Check permissions and combine the resulting page number with the original 12-bit offset. Fetch needs X. Data needs R for reads or W for writes. MXR permits a read from an execute-only mapping. An S-mode data access to a U page needs SUM. SUM does not permit S-mode instruction fetch from a U page.

The [four-entry direct-mapped TLB](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/sv32_tlb.rb) indexes by the low two VPN bits and stores the VPN, root, PPN and R/W/X/U permissions. The model flushes all entries on SFENCE.VMA or a `satp` write. It omits a full ASID-tagged cache and hardware accessed/dirty-bit maintenance. Inspect the [permission tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/sv32_permission_checks_spec.rb) and the [virtual UART access](../showcase/risc-v-rv32i.md#follow-a-virtual-store-to-the-uart) for examples.

This check fills one translation. Changing the root invalidates the match without changing the stored entry. Returning to the first root hits until a flush.

```ruby
require 'circt/examples/riscv'

tlb = CIRCT::Examples::RISCV::Sv32Tlb.new('itlb')
clock = lambda do
  [0, 1].each do |level|
    tlb.set_input(:clk, level)
    tlb.propagate
  end
end
tlb.set_input(:rst, 1)
clock.call
tlb.set_input(:rst, 0)
tlb.set_input(:fill_en, 1)
tlb.set_input(:fill_root_ppn, 1)
tlb.set_input(:fill_vpn, 0x40000)
tlb.set_input(:fill_ppn, 0x10000)
tlb.set_input(:fill_perm_r, 1)
tlb.set_input(:fill_perm_w, 1)
clock.call
tlb.set_input(:fill_en, 0)
tlb.set_input(:lookup_en, 1)
tlb.set_input(:lookup_vpn, 0x40000)
hits = [1, 2, 1].map do |root|
  tlb.set_input(:lookup_root_ppn, root)
  tlb.propagate
  tlb.get_output(:hit)
end
tlb.set_input(:flush, 1)
clock.call
raise 'root tag' unless hits == [1, 0, 1]
raise 'flush' unless tlb.get_output(:hit).zero?
p hits
```

## Physical memory and devices

The runner supplies a single-hart platform. Its [IR harness](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/ir_harness.rb) and [pipeline harness](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/ir_harness.rb) can delegate whole clock batches to the native runner. The [RTL memory adapter](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/hdl_memory.h) implements the device interface on the RTL paths. The following register descriptions refer to the Ruby device models.

| Base | Device | Observation |
| --- | --- | --- |
| `0x02000000` | [CLINT](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/clint.rb) | Software interrupt, 64-bit timer and compare |
| `0x0C000000` | [PLIC](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/plic.rb) | External sources 1 and 10 |
| `0x10000000` | [UART](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/uart.rb) | Eight byte registers for console I/O |
| `0x10001000` | [VirtIO block](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/virtio_blk.rb) | Disk queue and completion interrupt |
| `0x80000000` | Guest RAM | xv6 kernel and conventional program entry |

### Timer and software requests

CLINT offset `0x0000` holds MSIP bit 0. `mtimecmp` is split at `0x4000` and `0x4004`, `mtime` at `0xBFF8` and `0xBFFC`, low word first. Word writes update the selected half. The timer advances by one per rising edge and asserts when `mtime ≥ mtimecmp`. Read high, low, high and retry on a high-word change. To move the deadline without a transient early match, write all ones to the compare low half, then the new high half, then the final low half.

### External interrupts

PLIC source 1 is VirtIO block. Source 10 is UART. Enable bit `n` controls source `n`. A three-bit priority must exceed the threshold. Equal priorities favor the lower ID. The Ruby model shares enable, threshold and in-service state across the two address sets.

| Offset from PLIC base | Register |
| --- | --- |
| `0x0004`, `0x0028` | Priorities for 1 and 10 |
| `0x1000` | Pending bits |
| `0x2000`, `0x2080` | Machine and supervisor enables |
| `0x200000`, `0x201000` | Machine and supervisor thresholds |
| `0x200004`, `0x201004` | Read to claim, write the same ID to complete |

A claim read changes state on the edge. Service the device before completing the claim so a live source cannot immediately reassert. The [short interrupt program](https://circt.io/blog/risc-v-xv6/#machine) uses `0x0C200004`. The [xv6 kernel](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/software/bin/xv6_kernel.asm#L11909-L11959) uses the supervisor address `0x0C201004`.

The test gives both sources the same priority and pulses them together. The second read returns zero while ID 1 is in service. After completion the waiting ID 10 is claimable.

```ruby
require 'circt/examples/riscv'

rv = CIRCT::Examples::RISCV
plic = rv::Plic.new('interrupts')
plic.set_input(:funct3, rv::Funct3::WORD)
access = lambda do |offset, value = nil|
  plic.set_input(:addr, rv::Plic::BASE_ADDR + offset)
  plic.set_input(:write_data, value || 0)
  plic.set_input(:mem_write, value.nil? ? 0 : 1)
  plic.set_input(:mem_read, value.nil? ? 1 : 0)
  plic.set_input(:clk, 0)
  plic.propagate
  response = plic.get_output(:read_data)
  plic.set_input(:clk, 1)
  plic.propagate
  response
end
plic.set_input(:rst, 1)
access.call(0)
plic.set_input(:rst, 0)
access.call(4, 3)
access.call(40, 3)
access.call(0x2080, (1 << 1) | (1 << 10))
plic.set_input(:source1, 1)
plic.set_input(:source10, 1)
access.call(0x1000)
plic.set_input(:source1, 0)
plic.set_input(:source10, 0)
first = access.call(0x201004)
busy = access.call(0x201004)
access.call(0x201004, first)
second = access.call(0x201004)
access.call(0x201004, second)
p [first, busy, second]
raise 'claim order' unless [first, busy, second] == [1, 0, 10]
```

### UART registers

With line control bit 7 (DLAB) clear, the first two registers select data and interrupt enable. Setting DLAB exposes the low and high divisor bytes at those offsets. The UART accepts byte and word transfers. LB sign-extends a byte with bit 7 set. Use LBU to preserve a character as an unsigned byte.

| Offset | Read | Write |
| ---: | --- | --- |
| 0 | Receive buffer, consuming the waiting byte | Low byte to transmitter |
| 1 | Interrupt enable | Enable receive or transmit requests |
| 2 | Interrupt identification, `0x04` receive, `0x02` transmit, `0x01` idle | FIFO control, including receive clear |
| 3 | Line control | Set DLAB and control bits |
| 4 | Modem control | Update modem control |
| 5 | Line status, `0x60` plus receive-ready bit 0 | — |
| 6 | Modem status, zero in this model | — |
| 7 | Scratch | Update scratch |

A host supplies `rx_valid` and `rx_data` until `rx_accept`. Monitor `tx_valid` and `tx_data` for accepted output. The model gives receive requests priority. Reading the identification register when it reports a transmit interrupt clears that pending indication. Probe [status polling](https://circt.io/blog/risc-v-load/#machine) and [the transmit edge](https://circt.io/blog/risc-v-transmit/#machine) separately.

### VirtIO block queue

The Ruby block device reports magic `0x74726976`, version 2 and device ID 2. It advertises zero optional feature bits. The default disk is 8 MiB with 512-byte sectors. Queue 0 holds up to eight descriptors.

| Offset | Register group |
| --- | --- |
| `0x000–0x00C` | Magic, version, device ID and vendor |
| `0x010/014`, `0x020/024` | Device features and selector, driver features and selector |
| `0x030/034/038`, `0x044` | Queue select, maximum size, selected size and ready |
| `0x050` | Queue notification |
| `0x060/064`, `0x070` | Interrupt status, interrupt acknowledgement and device status |
| `0x080/084`, `0x090/094`, `0x0A0/0A4` | Low/high pairs for descriptor table, available ring and used ring |
| `0x100/104` | Capacity in sectors |

Set the queue size and nonzero ring addresses, mark the queue ready and set DRIVER_OK in device status. The model also accepts legacy queue placement through guest page size, alignment and PFN at `0x028`, `0x03C` and `0x040`. Writing zero to status resets device state.

The [queue service path](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/virtio_blk.rb#L312-L382) expects a three-descriptor chain. The header contains type and sector, the second descriptor points to data, and the last receives status. Type 0 copies disk data into guest memory. Type 1 copies memory to disk. Publish the head index to the available ring, advance its index and notify queue zero. On completion inspect the used index, status byte (zero for success) and interrupt bit 0. Acknowledge the device interrupt, then complete the PLIC claim. The [queue tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/virtio_blk_harness_spec.rb) show the order of guest-memory operations.

## Compare the cores with a UART program

This is the [ten-instruction echo program](https://github.com/circtio/circt-web/blob/main/widgets/books/risc-v/program.rb#L20-L34) from the book. The test changes the input schedule to run both cores for the same bounded interval. It injects one byte after eight clocks and checks the exact output sequence. With this image and the IR interpreter the single-cycle PC reaches `0x80000008` and the pipeline PC reaches `0x80000004` at clock 56. Both have transmitted `0x41` exactly once.

Run with the [workspace bundle and native runtime](../installation/getting-started.md). Save as `echo.rb` at the workspace root and run `bundle exec ruby -Ilib echo.rb`. The [headless runner](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/headless_runner.rb) accepts bytes. `pack('V*')` serializes the assembler's words in little-endian order. Set the entry PC separately after loading at a nonzero address.

<!-- test:native -->
```ruby
require 'circt'
require 'circt/examples/riscv'
root = ENV.fetch('CIRCT_WORKSPACE', Dir.pwd)
require File.join(root, 'examples/riscv/utilities/runners/headless_runner')

rv = CIRCT::Examples::RISCV
a = rv::Assembler
base = 0x8000_0000
words = [
  a.lui(11, 0x10000),
  a.lbu(1, 11, 5), a.andi(1, 1, 1), a.beq(1, 0, -8),
  a.lbu(10, 11, 0),
  a.lbu(1, 11, 5), a.andi(1, 1, 32), a.beq(1, 0, -8),
  a.sb(10, 11, 0), a.jal(0, -32)
]
[:single, :pipeline].each do |core|
  board = rv::HeadlessRunner.new(mode: :ir, sim: :interpret, core: core)
  begin
    board.load_program_bytes(words.pack('V*').bytes, base_addr: base)
    board.set_pc(base)
    board.run_steps(8)
    board.cpu.uart_receive_byte(0x41)
    board.run_steps(48)
    raise 'payload' unless board.cpu.read_reg(10) == 0x41
    raise 'UART' unless board.cpu.uart_tx_bytes == [0x41]
    p [core, board.cycle_count, board.cpu_state[:pc], board.cpu.uart_tx_bytes]
  ensure
    board.cpu.sim.close
  end
end
```

`board.cpu.read_reg(index)` selects the debug register port. The IR harness raises on direct register writes. Use program instructions to initialize registers. `uart_receive_text` queues several input bytes, `uart_tx_bytes` captures output, and `clear_uart_tx_bytes` starts a new observation interval. The harness also exposes `set_interrupts`, `set_plic_sources` and `load_virtio_disk` for individual device tests.

## Runner selection

The [CLI](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/bin/riscv) starts through `bundle exec circt examples riscv`. Choose a positional raw binary, `--xv6` or `--linux`. For raw code, `--address` selects the load location and `--pc` the initial PC. Supply both when moving a raw image away from zero. The default text display reads an 80 × 24 memory rectangle with stride 80. `--io uart` selects serial output. Both guest modes force UART.

| Mode | Core and dependencies |
| --- | --- |
| `--mode ir` | [Native IR runner](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/ir_runner.rb) with `--sim compile` by default, also `interpret` and `jit`. `--core single` is the default. `--core pipeline` selects the five-stage implementation |
| `--mode ruby` | [Ruby runner](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/ruby_runner.rb) drives the IR interpreter harness through Ruby and disables native batching. It still needs the IR toolchain |
| `--mode netlist` | The headless runner falls back to IR. Use `effective_mode` to record which path ran |
| `--mode verilog` | [Verilator](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/verilator_runner.rb) compiles generated RTL. Only the single-cycle core is selected |
| `--mode circt` | [Arcilator](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/arcilator_runner.rb) requires firtool, Arcilator, LLVM and native compile/link tools. Only the single-cycle core is selected |

For both RTL modes, a pipeline request warns and switches to `single`. `--sim` does not select the RTL engine. Use `--headless --cycles N` to bound a run. `--speed` sets the interactive chunk size and supplies a default cycle count for headless runs. See [all RISC-V options](cli.md#risc-v).

## Guest images and entry points

The [workspace images](https://github.com/circtio/circt-workspace/tree/main/examples/riscv/software/bin) include the files needed for both guests. The command-line loader expects these paths relative to `examples/riscv/software/bin/` unless overridden. A loaded guest needs a native runner with the relevant memory and device support, or one of the RTL runners. The [short boot guide](../showcase/risc-v-rv32i.md#boot-a-guest) covers launch commands.

| File or generated code | Address or destination | Override |
| --- | --- | --- |
| `xv6_kernel.bin` | `0x80000000` | `--kernel FILE` |
| `xv6_fs.img` | VirtIO disk byte offset zero | `--fs FILE` |
| Linux bootstrap | Kernel base minus `0x1000`, normally `0x803FF000` | Follows the kernel base |
| `linux_kernel.bin` | `0x80400000` | `--kernel FILE`, `--kernel-addr ADDR` |
| `linux_initramfs.cpio` | `0x84000000` | `--initramfs FILE`, `--initramfs-addr ADDR` |
| `linux_virt.dtb` | `0x87F00000` | `--dtb FILE`, `--dtb-addr ADDR` |

### xv6 loading and console

`bundle exec circt examples riscv --xv6` loads the kernel and filesystem, clears earlier serial output and starts at `0x80000000`. `--pc` can override execution entry while the kernel load location stays fixed. During [fast boot](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/headless_runner.rb#L637-L657) the loader scans aligned words in the in-memory kernel copy and changes LUI upper fields matching `0x88000` to `0x80200`. This reduces the guest physical memory limit used by initialization. The source image stays unchanged. Account for the patch when comparing a disassembly with program memory, especially with a custom kernel.

The [shell regression](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/xv6_shell_io_spec.rb) waits for `init: starting sh`, then the `$ ` prompt, then checks a command response. Boot progress spans millions of clocks. A small bounded run checks loading and early execution only. If the prompt is present but input stalls, inspect UART receive enable, PLIC source 10 and the supervisor claim register. If process startup stalls before the shell, also check queue 0 completion and PLIC source 1.

For a console check on the bundled image, run the single-cycle core with the compiled IR engine. Wait for a prompt, then call `board.cpu.uart_receive_text("echo 42\n")` on the headless board. Check for the echoed command, a separate line containing `42` and another prompt. Serial echo alone only establishes that the guest received the characters. In a sampled run the first prompt had appeared by 22.5 million clocks and the second by 24.65 million. Use these figures to size a timeout, and use the UART bytes to decide whether the command succeeded.

### Linux handoff

`bundle exec circt examples riscv --linux` requires kernel, initramfs and device tree paths. The [programmatic loader](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/headless_runner.rb#L152-L216) also supports optional data images. Keep all regions non-overlapping and reserve the 4 KiB immediately before the kernel for bootstrap code.

1. The loader patches `linux,initrd-start` and `linux,initrd-end` in a copy of the supplied device tree when both it and the initramfs are present. The end is exclusive. On the pipeline path the loader also attempts to set the ISA string to `rv32imafsu_zicsr_zifencei` and command line to `console=ttyS0 rdinit=/sbin/init quiet` within the existing property sizes.
2. It writes the kernel, data images and [bootstrap](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/headless_runner.rb#L684-L841), then starts at the bootstrap address. `--pc` overrides the eventual kernel entry.
3. The bootstrap installs a machine trap handler, enables counter access, programs delegation and sets MPP for supervisor execution. It passes hart 0 in x10 and the DTB pointer in x11, writes `mepc` and executes MRET.
4. A small SBI handler serves base queries, timer programming and selected legacy calls. The legacy output path writes to the UART. Legacy input returns −1. Inspect the UART driver for interactive receive behavior.

Read the [Linux boot trace](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/linux_boot_milestones_spec.rb) in order. The `Linux version` banner can contain a build number such as `#2`. A search for `#` across the entire log can therefore report a shell before the kernel has started a single user process. Look for a prompt in the bytes after `Run /sbin/init as init process` or `Run /init as init process`. If the console requests activation, send a newline.

At the prompt, send `board.cpu.uart_receive_text("echo 42\n")`. The UART should return a line containing only `42` followed by another prompt. An echoed `echo 42` alone proves only that the terminal received the input. If Linux reports a missing init program or root filesystem, check the archive, DTB bounds and boot arguments against the [device tree source](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/software/bin/linux_virt.dts).

## Web presets and diagnosis

[Open xv6](https://circt.io/simulator/?runner=riscv) with the [xv6 preset](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/config.json) or [open Linux](https://circt.io/simulator/?runner=riscv_linux) with the [Linux preset](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/config_linux.json). Both use the serial terminal and kernel source maps. The Linux preset includes the bootstrap at `0x803FF000`. If the console stays blank, open **System** and expand **Runner signals and event log** to check that the images loaded. See [runner controls and memory](web-simulator.md#runner-presets).

| Symptom | First checks |
| --- | --- |
| Missing kernel, filesystem, DTB or archive | Verify the selected guest, exact paths and nonempty files. The CLI requires one guest at a time |
| Tool or backend unavailable | Confirm the [workspace setup](../installation/getting-started.md#get-the-workspace), native engines and selected compiler. On the CIRCT RTL path verify `arcilator` and the native linker as well as `firtool` |
| Correct first fetch, unexpected trap | Match the expanded instruction to the PC in its own stage. Capture cause, trap value, privilege, `satp` and both page-table words |
| No transmit despite a store address | Check `data_we`, fault suppression, DLAB and the low output byte. Observe TX after the accepting edge |
| Stuck in a handler | Check pending bits, delegation, the device's interrupt acknowledgement and the completed claim ID |
| Different results across processors | Compare [single-cycle](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/differential_spec.rb) and [pipeline](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/pipeline_differential_spec.rb) architectural results. Compare [runner parity](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/ir_runner_backend_parity_spec.rb) at a common execution boundary |
