---
title: "CPU8 instruction set and bus cycles"
tags:
  - reference
  - cpu8
  - ruby
---

CPU8 is the [accumulator machine](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/cpu.rb) in `circt-cpu8`. Instructions and data share one byte-wide port into a 64 KiB address space. An instruction takes several clocks because fetch, operand reads and stores all compete for that port. See [CPU8 instruction timing](../showcase/8bit-cpu.md) for the first program and the [interactive block diagram](https://circt.io/blog/series/cpu8/) for connections to the implementing Ruby classes.

## Processor interface

`require 'circt/examples/cpu8'` exposes `CIRCT::Examples::CPU8`. Its `CPU` class describes the hardware. Its `Harness` class connects the memory port to RAM and drives the clock.

| Pin | Direction and width | Meaning |
| --- | --- | --- |
| `clk`, `rst` | In, 1 each | Rising edge and active-high reset |
| `mem_addr` | Out, 16 | Byte address selected by the controller |
| `mem_read_en`, `mem_write_en` | Out, 1 each | Valid transfer in the current state |
| `mem_data_in` | In, 8 | Read data, stable before the rising edge |
| `mem_data_out` | Out, 8 | Accumulator on a store or return address on a call |
| `pc_out`, `acc_out`, `sp_out` | Out, 16, 8, 8 | Program counter, accumulator and stack pointer |
| `state_out`, `zero_flag_out`, `halted` | Out, 8, 1, 1 | Control state, stored zero flag and halt indication |

The [datapath](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/cpu.rb#L184-L279) captures the opcode in one register and up to two operand bytes in separate registers. A memory read can fill a data latch or one of two indirect address latches. The ALU combines the data latch with ACC. Loads bypass the ALU. The PC selects the sequential address, a short target, a concatenated target or the return byte.

To drive the pins yourself, assert reset, propagate a low and a high clock, then lower the clock and release reset. The initial control state is `$00`, PC and ACC are zero, SP is `$FF` and the stored zero flag is clear. A subsequent clock enters fetch. At each transfer, sample the request **before** advancing the clock. The [Ruby harness](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/harness.rb#L393-L433) commits a pending write, drives read data from the selected address, then propagates low and high. Its RAM responds combinationally. There is no wait-state input.

## Byte encodings

The [decoder](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/instruction_decoder.rb) takes an opcode byte and the stored zero flag. In the table each pair of hex digits represents one byte. `n` is the low nibble of the opcode. `aa` is a separate unsigned address byte and `vv` a literal. `M[x]` denotes a byte at address `x`.

| Bytes | Operation | Result | Clocks |
| --- | --- | --- | ---: |
| `00` | NOP | Advance | 3 |
| `1n`, `n = 2…F` | LDA | ACC ← M[n] | 4 |
| `11 aa` | LDA direct | ACC ← M[aa] | 5 |
| `10 hh ll` | LDA indirect | ACC ← M[256 × M[hh] + M[ll]] | 8 |
| `2n`, `n = 2…F` | STA | M[n] ← ACC | 3 |
| `21 aa` | STA direct | M[aa] ← ACC | 4 |
| `20 hh ll` | STA indirect | M[256 × M[hh] + M[ll]] ← ACC | 7 |
| `3n`, `4n` | ADD, SUB | Add or subtract M[n] | 4 |
| `5n`, `6n`, `7n` | AND, OR, XOR | Combine ACC with M[n] bit by bit | 4 |
| `8n`, `9n` | JZ, JNZ | Jump to n if Z is set or clear, respectively | 3 |
| `A0 vv` | LDI | ACC ← vv | 4 |
| `Bn` | JMP | PC ← n | 3 |
| `Cn`, `n = 1…F` | CALL | Push return byte and jump to n | 4 |
| `C0 aa` | CALL direct | Push return byte and jump to aa | 5 |
| `D0` | RET | Pop a return byte into PC | 4 |
| `En` | DIV | ACC ← unsigned quotient of ACC and M[n] | 4 |
| `F0` | HLT | Enter halt with PC pointing at HLT | 2 |
| `F1 aa` | MUL | ACC ← low byte of ACC × M[aa] | 5 |
| `F2` | NOT | Invert every bit of ACC | 3 |
| `F3 aa` | CMP | Set Z if ACC equals M[aa], preserve ACC | 5 |
| `F8 hi lo`, `FA hi lo` | JZ_LONG, JNZ_LONG | Conditional jump to 256 × hi + lo | 5 |
| `F9 hi lo` | JMP_LONG | PC ← 256 × hi + lo | 5 |

Clock counts run from fetch to the next fetch or halt. Add one clock to leave reset on the first instruction. The counts assume a valid stack operation. Both outcomes of a conditional jump cost the same number of clocks.

A result written to ACC replaces Z with the zero test of that byte. CMP uses the [ALU subtraction path](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/arithmetic/alu.rb) without enabling ACC. Arithmetic wraps modulo 256. Division by zero selects a zero result. The CPU stores only Z, so software cannot branch on the ALU carry, signed overflow or divide-by-zero output. Stores and jumps preserve Z.

### Address formation

- A short branch uses an **absolute** low address. `8A` taken at `$4020` goes to `$000A`. The same branch with Z clear continues at `$4021`. Address arithmetic wraps at 16 bits.
- The first byte fetched after a long jump opcode is the **high** byte, even though the datapath names that register `operand_lo`. The [address selector](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/cpu.rb#L291-L357) concatenates it with the next byte in fetch order.
- The two bytes after `10` or `20` are **addresses of pointer bytes**. With `M[$0E] = $08` and `M[$0F] = $10`, `20 0E 0F` stores to `$0810`. The two pointer cells may be anywhere in page zero and need not be adjacent.
- CALL writes the low eight bits of PC plus instruction length to `M[SP]` and then decrements SP. RET reads `M[SP+1]`, increments SP and zero-extends the byte to the PC width. A call at `$0320` therefore returns to page zero. The [stack pointer](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/sequential/stack_pointer.rb) reports empty at `$FF` and full at `$00`. An empty return or a call on a full stack halts the core.

## Control signals and state codes

`instr_length` and `pc_src` each use two bits. Source 0 adds the instruction length, 1 selects the short operand and 2 selects the long address. `branch`, `jump`, `call`, `ret` and `halt` classify the transfer. `alu_op` selects the four-bit ALU function. `is_lda` enables the load bypass and `alu_src` selects the immediate for LDI. `reg_write` requests an ACC write. `mem_read` and `mem_write` describe the operation, while the externally visible enables describe **one bus cycle**. The flags `lda_indirect` and `sta_indirect` insert pointer reads.

| `state_out` | Bus or register action |
| --- | --- |
| `00` | RESET advances to FETCH |
| `01` | FETCH reads the opcode at PC |
| `02` | DECODE selects the path, checks halt and stack conditions |
| `03`, `04` | FETCH_OP1 and FETCH_OP2 read PC + 1 and PC + 2 |
| `05` | READ_MEM latches data from the zero-extended operand address |
| `06` | EXECUTE performs enabled register and flag writes or resolves the transfer |
| `07` | WRITE_MEM commits a short or direct store |
| `08`, `09` | CALL_PUSH writes the return address or RET_POP latches the saved byte |
| `0A`, `0B` | READ_PTR_HI and READ_PTR_LO read the two pointer cells |
| `0C`, `0D` | WRITE_INDIRECT stores ACC or READ_INDIRECT latches data |
| `FF` | HALT holds until reset |

The [controller](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/control_unit.rb#L133-L205) returns from either store directly to FETCH. An ordinary sequential instruction can advance PC as early as DECODE or its last operand fetch. A change in PC alone does not prove a store has reached memory. Check `mem_write_en` and the address in the same sample, then check memory after the edge.

## Program loading and stepping

Run each Ruby block from an [initialized workspace](../installation/getting-started.md) using `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib example.rb`. Each block is independent.

| Ruby harness operation | Behavior |
| --- | --- |
| `load_program(bytes, address)` | Copy into zero-initialized RAM, wrapping addresses at 64 KiB. Set `pc=` separately. |
| `memory.read(address)`, `memory.write(address, value)` | Inspect or set a byte. `read_memory` and `write_memory` are harness shortcuts. |
| `reset` | Reset CPU, halt state and count. RAM survives. |
| `clock_cycle` | Advance the bus one clock. This low-level method leaves `cycle_count` unchanged. |
| `step` | Starting at reset or fetch, complete one instruction and count the clocks. |
| `run(limit)` | Run for at most that many clocks and return the number consumed. Check `halted` separately. |
| `pc`, `sp`, `acc`, `zero_flag`, `state` | Sample architectural state. `cpu.get_output(:mem_addr)` accesses an individual output. |

This test records both the pushed address and the state after the return. The subroutine adds ten to the initial five.

```ruby
require 'circt/examples/cpu8'

board = CIRCT::Examples::CPU8::Harness.new
board.load_program([0xa0, 5, 0xc5, 0xf0, 0, 0x3f, 0xd0])
board.write_memory(15, 10)
2.times { board.step }
raise 'call' unless [board.pc, board.sp, board.read_memory(0xff)] == [5, 0xfe, 3]
2.times { board.step }
raise 'return' unless [board.pc, board.sp, board.acc] == [3, 0xff, 15]
raise 'halt' unless board.run(2) == 2 && board.halted
puts board.cycle_count
```

The result is 19 clocks, including reset exit. For a [native run](../installation/dev-environment.md#add-native-simulation), use `CIRCT::Examples::CPU8::FastHarness.new(nil, sim: :compile)`, load through `memory.load` and use `run` or `run_cycles`. The [ArcToGPU parity test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/8bit/hdl/cpu/arcilator_gpu_parity_spec.rb) documents the optional GPU runner and host prerequisites. There is no CPU8 CLI subcommand.

## Assembler and loops

The [workspace assembler](https://github.com/circtio/circt-workspace/blob/main/spec/support/cpu_assembler.rb) resolves a label to a byte offset plus the base passed to `Assembler.build`. The base affects encoding. Load the emitted array at the same address. The assembler always emits two bytes for CALL. For LDA and STA, integers 2 through 15 select the compact encoding. An array `[high_cell, low_cell]` requests indirect addressing. Use long jump mnemonics for targets outside the first 16 bytes. The hardware has no extended address byte for ADD, SUB or the other nibble-only operations.

Here a countdown multiplies an eight-bit product by each successive value of N. Code starts at `$0300`, so both jumps need a full address. The loop multiplies before it decrements, with a separate zero check to handle 0! correctly.

```ruby
require 'circt/examples/cpu8'
require File.join(ENV.fetch('CIRCT_WORKSPACE', Dir.pwd), 'spec/support/cpu_assembler')

base = 0x0300
image = Assembler.build(base) do |p|
  p.label :loop
  p.instr :LDA, 14
  p.instr :JZ_LONG, :done
  p.instr :MUL, 15
  p.instr :STA, 15
  p.instr :LDA, 14
  p.instr :SUB, 13
  p.instr :STA, 14
  p.instr :JMP_LONG, :loop
  p.label :done
  p.instr :HLT
end
{0 => 1, 5 => 120, 6 => 208}.each do |n, expected|
  board = CIRCT::Examples::CPU8::Harness.new
  board.load_program(image, base)
  board.pc = base
  board.memory.load([1, n, 1], 13)
  board.run(500)
  raise "factorial #{n}" unless board.halted && board.read_memory(15) == expected
end
```

Six factorial is 720. The stored result is 208, the low byte. For direct addition and explicit wraparound, use the [six-instruction trace](../showcase/8bit-cpu.md#run-the-cpu8-harness-in-ruby).

## Memory and display conventions

The harness provides one flat memory. The [browser runner](https://github.com/circtio/circt-workspace/blob/main/examples/8bit/config.json) assigns roles to parts of it.

| Byte addresses | Use |
| --- | --- |
| `$0000–$000F` | Nibble-addressable scratch cells and short jump targets |
| `$0000–$00FF` | Direct data, pointers and the downward-growing return stack |
| `$00FE–$00FF` | Browser keyboard data and strobe. These alias the first two stack locations. |
| `$0800–$0F7F` | 80 × 24 text display, linear rows of 80 bytes |

For row `r` and column `c` starting at zero, store at `$0800 + 80 × r + c`. The renderer displays ASCII 32 through 126. The [X program](https://github.com/circtio/circt-workspace/blob/main/examples/8bit/software/asm/print_x_row10_col10.asm) puts `$58` at `$0B2A`. A calculation done entirely in ACC loses high bits of the row offset starting at row 4. Compute the address as two bytes. The [display chapter](https://circt.io/blog/cpu8-display/#machine) probes both pointer reads and the resulting write.

The [browser CPU8 runner](https://circt.io/simulator/?runner=cpu) loads the Conway program at zero and starts at `$0020`. Load address and entry point are independent. See the [software catalog](https://github.com/circtio/circt-workspace/blob/main/examples/8bit/software/programs.json) for other images and the [instruction tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/8bit/hdl/cpu/hdl_cpu_instructions_spec.rb) for core behavior.
