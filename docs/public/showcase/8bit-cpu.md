---
title: "CPU8: an 8-bit processor"
date: 2025-04-20
tags:
  - showcase
  - cpu
  - tutorial
---

CPU8 is the smallest processor in these examples. In this guide you follow it as it adds 5 and 3, first in the simulator and then in a Ruby program. The whole program has six instructions and takes 21 clock cycles.

<a id="instruction-encoding-and-memory-layout"></a>

## The program

CPU8 does its arithmetic in one 8-bit register called the accumulator (ACC). A second register, the program counter (PC), holds the address of the next instruction. PC is 16 bits wide, so the processor can use 65,536 bytes of memory.

The program starts at address `$20` and saves its results at `$0E` and `$0F`. The dollar sign marks a hexadecimal number.

| Address | Bytes | Instruction | Effect |
| --- | --- | --- | --- |
| `$20` | `A0 05` | `LDI #$05` | Load 5 into ACC |
| `$22` | `2E` | `STA $0E` | Save 5 at `$0E` |
| `$23` | `A0 03` | `LDI #$03` | Load 3 into ACC |
| `$25` | `3E` | `ADD $0E` | Add the byte at `$0E` to ACC |
| `$26` | `2F` | `STA $0F` | Store the sum at `$0F` |
| `$27` | `F0` | `HLT` | Halt |

The [instruction decoder](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/instruction_decoder.rb#L38-L61) looks at the upper four bits of a byte to find out what to do. After `$A0`, the next byte is the value to load. In `$2E`, the 2 means "store" and the E is the address, `$0E`, so the whole instruction fits in one byte.

<a id="trace-an-addition-from-the-alu-to-ram"></a>

## Watch the addition happen

The sum is calculated before it is stored, and you can see each step on a different clock cycle.

1. Keep the inputs at 5 and 3.
2. Open **Probes**, add `alu__result` and select **Apply**. This is the output of the ALU, the arithmetic unit.
3. Under **Probe**, select `mem_addr`, enter `15` and choose **Run until**. The processor stops at clock 18, when it is about to store the answer at `$0F`.
4. In **Trace**, select each of the clocks in the table below.

<div data-lab="cpu"><a hidden href="https://circt.io/embed/v1/index.html?demo=cpu&view=inspect">Open this circuit on circt.io</a></div>

| Clock | What you see | What it means |
| --- | --- | --- |
| 15 | `alu__result` is `0x08` but `acc_out` is still `0x03` | The ALU has the answer, but no register has stored it yet. |
| 16 | `acc_out` changes to `0x08` | The accumulator has stored the answer. |
| 18 | `mem_addr` is `0x000F`, `mem_data_out` is `0x08` and `mem_write_en` is 1 | The processor is asking memory to store the answer. |

Step once more to complete the write. **Tests** checks the same program on a separate copy of the processor.

<a id="run-the-cpu8-harness-in-ruby"></a>

## Run the same program in Ruby

This program runs the same six instructions on your computer. Save it as `sum.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby sum.rb`. It needs the `circt-examples` gem but no compiler.

```ruby
require 'circt/examples/cpu8'

cpu = CIRCT::Examples::CPU8::Harness.new
a, b = 5, 3
program = [0xA0, a, 0x2E, 0xA0, b, 0x3E, 0x2F, 0xF0]
cpu.load_program(program, 0x20)
cpu.pc = 0x20

puts 'Clocks   PC   ACC   $0E   $0F'
6.times do
  cpu.step
  puts format('%6d  $%02X   %3d   %3d   %3d', cpu.cycle_count, cpu.pc,
              cpu.acc, cpu.read_memory(0x0E), cpu.read_memory(0x0F))
end

raise 'CPU did not halt' unless cpu.halted
raise 'Wrong sum' unless cpu.read_memory(0x0F) == ((a + b) & 0xFF)
```

```text
Clocks   PC   ACC   $0E   $0F
     5  $22     5     0     0
     8  $23     5     5     0
    12  $25     3     5     0
    16  $26     8     5     0
    19  $27     8     5     8
    21  $27     8     5     8
```

The [harness](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/harness.rb#L322-L350) connects the processor to memory and drives its clock. `load_program` copies the bytes into memory, and setting `cpu.pc` tells the processor where to begin.

Each row shows the state after one instruction. `ADD` takes four clocks, because the [control unit](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-cpu8/lib/circt/examples/cpu8/hdl/cpu/control_unit.rb#L134-L142) has to fetch it, decode it, read the saved byte and then add. The write you saw at clock 18 appears here in the row for clock 19, because this program only looks at memory once the instruction has finished.

<a id="verify-eight-bit-wraparound"></a>

## Add numbers that don't fit

Change `a, b = 5, 3` to `a, b = 253, 3` and run the program again. The true sum is 256, which needs nine bits. The accumulator has only eight, so it keeps zero.

Try the same numbers in the simulator above. Memory at `$0F` was zero before the program ran, and it is still zero afterwards, so how do you know that anything was written? Look at `mem_write_en`. It is 1 at clock 18, which shows that the processor really did store a zero.

A longer [checksum program](https://circt.io/embed/v1/index.html?demo=cpu&view=inspect&preset=checksum&checkpoint=store) does the same thing at clock 32.

<a id="indirect-stores-to-display-memory"></a>

## Write a character to the screen

The screen is part of memory, so a program can draw a character by storing a byte at the right address. A screen address is too large to fit in a one-byte instruction. The program therefore puts the address in memory at `$0E` and `$0F`, and uses an **indirect store**, which looks up the address there.

This program draws an X by storing `$58` at `$0B2A`. Find the moment when `mem_write_en` is 1 and check the address.

<div data-lab="cpu" data-preset="x"><a hidden href="https://circt.io/embed/v1/index.html?demo=cpu&view=inspect&preset=x">Open this circuit on circt.io</a></div>

The checksum program uses the same technique to [show its result](https://circt.io/embed/v1/index.html?demo=cpu&view=inspect&preset=checksum&checkpoint=display), and another demo draws a [Mandelbrot set](https://circt.io/embed/v1/index.html?demo=cpu&view=inspect&preset=checksum&checkpoint=pixel).

Next, read the [CPU8 book](https://circt.io/books/cpu8/), or [open CPU8 in the full simulator](https://circt.io/simulator/?runner=cpu) to explore its memory and schematic.

**Reference** · [CPU8 reference](../reference/cpu8.md)
