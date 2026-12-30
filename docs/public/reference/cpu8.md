---
title: "CPU8 reference"
tags:
  - reference
  - cpu8
  - ruby
---

CPU8 is a small eight-bit processor that comes with the examples. It has one main register, the **accumulator** (ACC), and one connection to memory for both instructions and data. Because everything shares that connection, an instruction takes several clock cycles.

This page lists its pins, instructions and timing. To see it run first, read [CPU8: an 8-bit processor](../showcase/8bit-cpu.md). The [series on CPU8](https://circt.io/blog/series/cpu8/) has an interactive diagram of its parts.

<a id="processor-interface"></a>

## Pins

Load the example with `require 'circt/examples/cpu8'`. In `CIRCT::Examples::CPU8`, the class [`CPU`](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/cpu.rb) is the processor, and `Harness` connects it to memory and runs the clock.

| Pin | Direction and width | Meaning |
| --- | --- | --- |
| `clk`, `rst` | In, 1 each | Clock and reset. Reset is active when 1. |
| `mem_addr` | Out, 16 | Memory address |
| `mem_read_en`, `mem_write_en` | Out, 1 each | A read or a write is happening in this cycle |
| `mem_data_in` | In, 8 | The byte read from memory. It must be ready before the clock rises. |
| `mem_data_out` | Out, 8 | The byte to write: ACC, or a return address during a call |
| `pc_out`, `acc_out`, `sp_out` | Out, 16, 8, 8 | Program counter, accumulator and stack pointer |
| `state_out`, `zero_flag_out`, `halted` | Out, 8, 1, 1 | [State](#states), zero flag, and whether the processor has stopped |

After a reset, PC and ACC are 0, SP is `$FF`, the zero flag is clear and the state is `00`. The first clock cycle after that only leaves the reset state.

### Connect your own memory

The harness does this for you. If you drive the pins yourself, do the following in each cycle:

1. With the clock low, call `propagate` and read `mem_addr` and the two enables.
2. For a read, set `mem_data_in`. For a write, store `mem_data_out`.
3. Raise the clock and call `propagate`.

The memory has to answer within the same cycle, because there is no way to make the processor wait.

<a id="byte-encodings"></a>

## Instructions

In this table, two hexadecimal digits are one byte.

- `n` is the second digit of the first byte. It's a number or an address from 0 to 15.
- `aa` is an address from 0 to 255, and `vv` is a value.
- `M[x]` is the byte in memory at address `x`.
- **Z** is the zero flag.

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

Clock cycles are counted from reading one instruction to reading the next. Add one for the first instruction after a reset. A conditional jump takes the same time whether or not it jumps.

### The zero flag

An instruction that changes ACC also sets Z if the result is 0, and clears it otherwise. CMP sets Z without changing ACC. Stores and jumps leave Z alone.

Arithmetic wraps around at 256, and dividing by zero gives 0. Z is the only flag, so a program can't test for a carry or an overflow.

<a id="address-formation"></a>

### Addresses that can surprise you

- **Short jumps go to an address, not a distance.** `8A` always jumps to `$000A`, even from `$4020`. Only the first 16 bytes can be reached this way. Use the long jumps for everything else.
- **Long jumps store the high byte first**, unlike the 6502.
- **Indirect loads and stores use the addresses of two pointer bytes.** If `M[$0E]` is `$08` and `M[$0F]` is `$10`, then `20 0E 0F` stores to `$0810`. The two bytes don't have to be next to each other.
- **A call saves only the low byte of the return address.** Calling from `$0320` therefore returns to somewhere below `$0100`. Use CALL and RET only in the first 256 bytes.
- **The stack is empty at `$FF` and full at `$00`.** Returning with an empty stack or calling with a full one stops the processor.

<a id="control-signals-and-state-codes"></a>

## States

`state_out` shows what the processor is doing in the current cycle.

| `state_out` | What happens |
| --- | --- |
| `00` | Leaves the reset state |
| `01` | Reads the first byte of an instruction |
| `02` | Decides what to do, and checks for a halt or a stack problem |
| `03`, `04` | Reads the second and third bytes |
| `05` | Reads a value from memory |
| `06` | Calculates, and writes ACC and Z, or jumps |
| `07` | Writes to memory |
| `08`, `09` | Saves or restores a return address |
| `0A`, `0B` | Reads the two pointer bytes |
| `0C`, `0D` | Writes or reads through the pointer |
| `FF` | Stopped, until the next reset |

After a store, the processor goes straight to the next instruction. PC may already have moved on before the store has reached memory, so to check a store, look at `mem_write_en` and `mem_addr`, and read the memory after the clock edge.

If you're reading the source code, these signals connect the [decoder](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/instruction_decoder.rb) with the [controller](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/control_unit.rb#L133-L205) and the [rest of the processor](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/cpu.rb#L184-L279).

| Signal | What it chooses |
| --- | --- |
| `alu_op`, `alu_src` | The operation, and whether it uses a value from the instruction |
| `is_lda` | A load, which goes to ACC without passing through the ALU |
| `reg_write` | Whether ACC changes |
| `mem_read`, `mem_write` | Whether the instruction uses memory at some point |
| `lda_indirect`, `sta_indirect` | Whether pointer bytes have to be read first |
| `instr_length` | The number of bytes |
| `pc_src` | The next address: 0 for the following instruction, 1 for a short jump, 2 for a long one |
| `branch`, `jump`, `call`, `ret`, `halt` | The kind of jump |

<a id="program-loading-and-stepping"></a>

## Run a program from Ruby

[Run the examples](../installation/getting-started.md#run-the-examples) explains how to run the code on this page.

| Harness method | What it does |
| --- | --- |
| `load_program(bytes, address)` | Copies a program into memory. It doesn't set the starting address, so use `pc=` if that isn't 0. |
| `read_memory(address)`, `write_memory(address, value)` | Reads or changes a byte. `memory.read` and `memory.write` do the same. |
| `reset` | Resets the processor and the cycle count. Memory keeps its contents. |
| `step` | Runs one instruction |
| `run(limit)` | Runs until the program stops, or for at most `limit` cycles. Returns the number of cycles. Check `halted` to see which it was. |
| `clock_cycle` | Runs one clock cycle. It isn't included in `cycle_count`. |
| `pc`, `sp`, `acc`, `zero_flag`, `state` | The current values. For any other pin, use `cpu.get_output(:mem_addr)`. |

This program loads 5, calls a subroutine that adds 10 and stops. The test checks the saved return address and the final result.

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

It prints the number of cycles, including the one after the reset:

```text
19
```

For a much faster run, use the [native compiler](../installation/dev-environment.md#build-the-native-simulation-engines) with `CIRCT::Examples::CPU8::FastHarness.new(nil, sim: :compile)`. Load programs with `memory.load` and run them with `run` or `run_cycles`. An [experimental version](https://github.com/circtio/circt-workspace/blob/main/spec/examples/8bit/hdl/cpu/arcilator_gpu_parity_spec.rb) runs on a GPU. There is no `circt examples` command for CPU8.

<a id="assembler-and-loops"></a>

## Write programs with the assembler

The workspace includes an [assembler](https://github.com/circtio/circt-workspace/blob/main/spec/support/cpu_assembler.rb), so that you can use instruction names and labels. Keep these points in mind:

- Pass the address where the program will be loaded to `Assembler.build`, and load it at that same address. Otherwise the jumps are wrong.
- Use the names ending in `_LONG` to jump anywhere beyond the first 16 bytes.
- For an indirect LDA or STA, pass the addresses of both pointer bytes as `[high, low]`.
- ADD, SUB and the other short instructions can only reach the first 16 bytes of memory.

This program calculates the factorial of the number at address 14 and leaves the result at 15. It checks for zero before multiplying, so that 0! correctly gives 1.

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
  puts "#{n}! = #{board.read_memory(15)}"
end
```

```text
0! = 1
5! = 120
6! = 208
```

6! is really 720, which doesn't fit in a byte. The lowest eight bits are 208.

<a id="memory-and-display-conventions"></a>

## Memory layout

All 64 KiB of memory are the same to the processor. The [browser version](https://circt.io/simulator/?runner=cpu) uses some addresses for its keyboard and screen.

| Addresses | Use |
| --- | --- |
| `$0000–$000F` | The only bytes that short instructions can reach |
| `$0000–$00FF` | Direct addresses, pointers and the stack, which grows down from `$00FF` |
| `$00FE–$00FF` | Keyboard in the browser. The stack uses the same two bytes, so a program can't use both. |
| `$0800–$0F7F` | Text screen in the browser, with 24 rows of 80 characters |

To show a character, store its ASCII code (32 to 126) at `$0800 + 80 × row + column`, where both count from 0. From row 4 on, `80 × row` no longer fits in a byte, so calculate the address in two parts. The [display article](https://circt.io/blog/cpu8-display/#machine) shows how, and there is a [short example](https://github.com/circtio/circt-workspace/blob/main/examples/8bit/software/asm/print_x_row10_col10.asm).

In the browser, the program Conway's Game of Life is loaded at address 0 and starts at `$0020`. The [catalog](https://github.com/circtio/circt-workspace/blob/main/examples/8bit/software/programs.json) lists the other programs, and the [tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/8bit/hdl/cpu/hdl_cpu_instructions_spec.rb) check every instruction.
