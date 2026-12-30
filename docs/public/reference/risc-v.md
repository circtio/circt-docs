---
title: "RISC-V reference"
tags:
  - reference
  - riscv
  - ruby
---

This page describes the two RISC-V processors in the examples: their pins, instructions, privilege levels and virtual memory. For the devices around them and for starting xv6 and Linux, see [RISC-V devices and operating systems](./risc-v-systems.md).

To see them run first, read [RISC-V cores and operating systems](../showcase/risc-v-rv32i.md) or the [series of articles](https://circt.io/blog/series/risc-v/).

| Processor | How it works |
| --- | --- |
| [Single-cycle](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/cpu.rb), `CPU` | Completes one instruction in every clock cycle |
| [Pipeline](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/cpu.rb), `Pipeline::CPU` | Splits each instruction into five steps and works on up to five at once |

Both have 32-bit registers, understand the same instructions and use the same pins.

<a id="processor-interface"></a>

## Pins

Load the example with `require 'circt/examples/riscv'`. The classes are in `CIRCT::Examples::RISCV`. Values have 32 bits unless the table says otherwise.

| Pin | Direction | Meaning |
| --- | --- | --- |
| `clk`, `rst` | In, 1 bit each | Clock and reset. Reset is active when 1. |
| `irq_software`, `irq_timer`, `irq_external` | In, 1 bit each | Interrupts |
| `inst_addr`, `inst_data` | Out, in | Address of an instruction, and the four bytes there |
| `data_addr`, `data_wdata`, `data_rdata` | Out, out, in | Address, value to write, and value read |
| `data_re`, `data_we` | Out, 1 bit each | A read or a write is happening. An atomic instruction can do both. |
| `data_funct3` | Out, 3 bits | [Size of the value](#size-of-a-value) |
| `inst_ptw_addr1`, `inst_ptw_addr0`, `inst_ptw_pte1`, `inst_ptw_pte0` | Out, out, in, in | Reads the [page tables](#virtual-memory) for instructions |
| `data_ptw_addr1`, `data_ptw_addr0`, `data_ptw_pte1`, `data_ptw_pte0` | Out, out, in, in | Reads the page tables for data |
| `debug_pc`, `debug_inst` | Out | Current address and instruction |
| `debug_x1`, `debug_x2`, `debug_x10`, `debug_x11` | Out | Four registers |
| `debug_reg_addr`, `debug_reg_data` | In, 5 bits, and out | Reads any register |

### Connect your own memory

The memory has to answer within the same clock cycle. While the clock is low, do the following:

1. Call `propagate`. If virtual memory is on, supply the page table entries and call it again.
2. Supply the instruction and the data that is read, and call it again.
3. If `data_we` is 1, remember the write.
4. Raise the clock.

Read the pins *before* the clock rises. After it, they already belong to the next instruction. A fault turns off `data_we`, so an address alone doesn't mean that something was written.

<a id="memory-width-and-byte-order"></a>

### Size of a value

| `data_funct3` | Load | Store | Size |
| --- | --- | --- | --- |
| `000` | LB | SB | One byte. A load treats it as signed. |
| `001` | LH | SH | Two bytes. A load treats them as signed. |
| `010` | LW | SW | Four bytes |
| `100` | LBU | – | One byte, unsigned |
| `101` | LHU | – | Two bytes, unsigned |

The lowest byte comes first in memory.

The [memory component](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/memory.rb) has 64 KiB by default. Its size has to be a power of two. Addresses beyond the end wrap around, so with a small memory `0x80000000` is the same as 0. To keep them apart, use `size: 1 << 32`, which takes up space only for the parts that are used.

<a id="single-cycle-datapath"></a>

## Single-cycle processor

In each clock cycle, the processor does all of this:

1. **Fetch.** It reads the instruction at the [program counter](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/program_counter.rb). A two-byte instruction is first [expanded](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/compressed_decoder.rb) to the usual four.
2. **Decode.** The [decoder](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/decoder.rb) finds out what to do. The [registers](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/register_file.rb) supply the values, and [another part](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/imm_gen.rb) puts together the constant in the instruction. Register x0 is always 0.
3. **Calculate.** The [ALU](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/alu.rb) calculates, and the [branch unit](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/branch_cond.rb) decides whether to jump. See [signed and unsigned comparisons](../showcase/risc-v-rv32i.md#compare-signed-and-unsigned-numbers).
4. **Use memory.** Loads and stores check their permission first.
5. **Write the result** to a register, and move to the next instruction.

`debug_inst` shows the expanded instruction, so it can differ from the bytes in memory.

<a id="five-stage-pipeline"></a>

## Pipelined processor

Here, each step has its own clock cycle, and the next instruction starts before the previous one has finished. Registers between the steps keep the values of each instruction.

| Step | What happens | Registers after it |
| --- | --- | --- |
| IF | Reads the instruction | [IF/ID](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/if_id_reg.rb) |
| ID | Decodes it and reads the registers | [ID/EX](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/id_ex_reg.rb) |
| EX | Calculates, decides jumps, and handles faults | [EX/MEM](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/ex_mem_reg.rb) |
| MEM | Reads or writes memory | [MEM/WB](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/mem_wb_reg.rb) |
| WB | Writes the result to a register | |

<a id="forwarding-stalls-and-redirects"></a>

### When instructions depend on each other

| Situation | What the processor does |
| --- | --- |
| An instruction needs a result that isn't in a register yet | [Takes it directly](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/forwarding_unit.rb) from a later step. If two are available, the newer one is used. This is called *forwarding*. |
| An instruction needs a value that is still being loaded | [Waits one cycle](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/pipeline/hazard_unit.rb), which is called a *stall* |
| A jump or a fault | Throws away the two instructions that had already started. This goes before waiting. |

You can [try forwarding](../showcase/risc-v-rv32i.md#use-a-result-before-it-has-been-saved) in the browser.

> [!WARNING]
> In the pipeline, `debug_pc` and `debug_inst` belong to different instructions: the first to the one being read, the second to the one being decoded. Use `id_pc` together with `id_inst`.

To compare the two processors, use something the program has completed, such as a store or a character sent. After the same number of cycles, they are at different points in the program.

<a id="compare-the-cores-with-a-uart-program"></a>

### Example: compare both processors

This program runs on both processors. It waits for a character, and sends it back. The test sends the letter A (`0x41`) and checks that it comes back exactly once.

You need the [workspace and native engines](../installation/dev-environment.md#build-the-native-simulation-engines). Save this as `echo.rb` in the workspace and run `bundle exec ruby -Ilib echo.rb`.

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
    puts format('%-8s PC %#x, sent %p', core, board.cpu_state[:pc], board.cpu.uart_tx_bytes)
  ensure
    board.cpu.sim.close
  end
end
```

```text
single   PC 0x80000008, sent [65]
pipeline PC 0x80000004, sent [65]
```

`load_program_bytes` doesn't set the starting address, which is why the example calls `set_pc`. To read a register, use `board.cpu.read_reg(index)`. Registers can't be set from Ruby, only by the program. To send several characters, use `uart_receive_text`.

<a id="instruction-encodings"></a>

## Instructions

The lowest seven bits of an instruction are its **opcode**.

| Opcode | Instructions |
| --- | --- |
| `0x33` | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND, and extensions |
| `0x13` | The same with a constant: ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI |
| `0x37`, `0x17` | LUI sets the upper 20 bits, and AUIPC adds them to PC |
| `0x03`, `0x23` | Loads and stores |
| `0x63` | Branches: BEQ, BNE, BLT, BGE, BLTU, BGEU |
| `0x6F`, `0x67` | Jumps that save the return address: JAL and JALR |
| `0x0F`, `0x73` | Memory ordering, and system instructions |

There are six ways to arrange the other bits. `rd` is the register for the result, `rs1` and `rs2` are the inputs, and `imm` is a constant.

| Format | Bits 31 to 7, from high to low | Used for |
| --- | --- | --- |
| R | funct7, rs2, rs1, funct3, rd | Calculations with two registers |
| I | imm[11:0], rs1, funct3, rd | Constants and loads |
| S | imm[11:5], rs2, rs1, funct3, imm[4:0] | Stores |
| B | imm[12], imm[10:5], rs2, rs1, funct3, imm[4:1], imm[11] | Branches |
| U | imm[31:12], rd | LUI and AUIPC |
| J | imm[20], imm[10:1], imm[11], imm[19:12], rd | JAL |

`rd` is in bits 11–7, `funct3` in 14–12, `rs1` in 19–15, `rs2` in 24–20 and `funct7` in 31–25. Constants are signed, except in the U format.

### Assembler

The [assembler](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/utilities/assembler.rb) has a Ruby method for each instruction. Watch out for the following:

- Branches and jumps take a distance in bytes.
- `lui` takes only the upper 20 bits. `lui(11, 0x10000)` puts `0x10000000` in x11.
- Loads take `(rd, rs1, offset)`, but stores take `(rs2, rs1, offset)`.

<a id="compressed-instructions"></a>

### Two-byte instructions

Common instructions also have a two-byte form, whose name starts with `C.`. Supported are ADDI4SPN, ADDI, NOP, LI, LUI, ADDI16SP, LW, SW, SLLI, SRLI, SRAI, ANDI, SUB, XOR, OR, AND, J, JAL, BEQZ, BNEZ, MV, ADD, JR, JALR, LWSP, SWSP and EBREAK. Any other causes an illegal instruction fault.

This example mixes both sizes and expands them. `pack_mixed` joins them in memory, so the second instruction starts at byte 2.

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
  puts format('byte %d: %#010x', pc, actual)
  raise 'expansion' unless actual == expected
  pc += decoder.get_output(:pc_step)
end
raise 'length' unless pc == 8
```

```text
byte 0: 0x00700513
byte 2: 0x00150513
byte 6: 0x00000013
```

<a id="extension-coverage"></a>

## Extensions

RISC-V adds features through extensions. This table shows what works.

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

> [!WARNING]
> The register `misa` and the assembler name more features than are complete. Check this table and the tests instead.

<a id="floating-point-and-vector-state"></a>

### Floating point and vectors

**Floating point is only partly correct.** Loading, storing, moving, comparing, minimum and maximum, sign changes and some conversions are [tested](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/rv32f_extension_spec.rb), in single and double precision. Arithmetic [converts the values to integers](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/cpu.rb#L1040-L1101) in between, so don't expect correct results with fractions, or correct rounding and exceptions.

**Vectors** have 128 bits, which means four values of 32 bits. The [tested instructions](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/rvv_extension_spec.rb) are VSETVLI, VMV.V.X, VMV.S.X, VMV.X.S, VADD.VV and VADD.VX, without masks.

<a id="privilege-csr-state-and-traps"></a>

## Privilege levels and faults

Code runs at one of three levels: machine (M) for firmware, supervisor (S) for the operating system and user (U) for programs. [Control registers](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/csr_file.rb), called CSRs, hold the settings.

| Purpose | Machine | Supervisor |
| --- | --- | --- |
| Status | `mstatus 0x300` | `sstatus 0x100` |
| Enable and pending bits | `mie 0x304`, `mip 0x344` | `sie 0x104`, `sip 0x144` |
| Trap target | `mtvec 0x305` | `stvec 0x105` |
| Return PC | `mepc 0x341` | `sepc 0x141` |
| Cause and value | `mcause 0x342`, `mtval 0x343` | `scause 0x142`, `stval 0x143` |
| Delegation and translation | `medeleg 0x302`, `mideleg 0x303` | `satp 0x180` |

`misa` is always `0x40341125`, and the registers that identify the processor are 0. `cycle` (`0xC00`, upper half `0xC80`) and `time` (`0xC01`, `0xC81`) both count clock cycles.

An interrupt, a fault or a system call is called a **trap**. The processor saves the address, the cause and the previous level, and jumps to the handler. MRET or SRET returns.

| Cause | Meaning |
| --- | --- |
| 2, 3 | Illegal instruction, or breakpoint |
| 8, 9, 11 | System call (ECALL) from U, S or M |
| 12, 13, 15 | Page fault for an instruction, a load or a store. `mtval` or `stval` has the address. |
| Bit 31 is 1 | Interrupt: 1 or 3 for software, 5 or 7 for the timer, 9 or 11 for a device. The first is for S, the second for M. |

After a page fault, the handler can fix the mapping and return to the same instruction. After an ECALL, it has to add 4 to the saved address first, or the call repeats forever.

If an interrupt doesn't arrive, check the pending bits (`mip`) first, then the enable bits (`mie`), the current level and finally the address of the handler. The [tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/linux_privilege_boot_spec.rb) show how levels change.

<a id="sv32-translation"></a>

## Virtual memory

With virtual memory, programs use addresses that are translated through **page tables**. This scheme is called Sv32. Bit 31 of `satp` turns it on, for the levels S and U only.

A virtual address has three parts: bits 31–22 are the index into the first table, bits 21–12 the index into the second, and bits 11–0 the position in the page.

1. The processor first looks in its cache of recent translations, the [TLB](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-riscv/lib/circt/examples/riscv/hdl/sv32_tlb.rb). It has four entries.
2. If the translation isn't there, it reads an entry of the first table, at `(root << 12) + 4 × index`, where `root` is the lower part of `satp`.
3. If that entry allows reading or executing, it maps a whole 4 MiB region. Otherwise, it gives the location of the second table.
4. An entry in the second table maps 4 KiB.
5. The processor checks the permissions: X for instructions, R for loads and W for stores.

Two bits change the permissions. MXR also allows loads from pages that can only be executed. SUM lets the supervisor use the data of user pages, but not execute them.

SFENCE.VMA and every write to `satp` empty the TLB. The model doesn't support address space numbers (ASIDs), and doesn't set the "accessed" and "dirty" bits.

This example stores one translation, for root 1. With root 2 it isn't found. After going back to root 1 it's found again, until the TLB is emptied. The [permission tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/riscv/sv32_permission_checks_spec.rb) and the [UART example](../showcase/risc-v-rv32i.md#write-through-virtual-memory) go further.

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
puts hits.join(" ")
```

```text
1 0 1
```

<a id="physical-memory-and-devices"></a>
<a id="timer-and-software-requests"></a>
<a id="external-interrupts"></a>
<a id="uart-registers"></a>
<a id="virtio-block-queue"></a>
<a id="runner-selection"></a>
<a id="guest-images-and-entry-points"></a>
<a id="xv6-loading-and-console"></a>
<a id="linux-handoff"></a>
<a id="web-presets-and-diagnosis"></a>

## Devices and operating systems

Memory addresses, the serial console, the disk, xv6, Linux and troubleshooting are described in [RISC-V devices and operating systems](./risc-v-systems.md).
