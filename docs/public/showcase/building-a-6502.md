---
title: "MOS 6502 processor"
tags:
  - showcase
  - mos6502
  - ruby
---

The MOS 6502 powered the Apple II and many other home computers of the 1970s and 80s. This version is written in Ruby. The guide starts with two simple instructions, then looks at a well-known quirk of the original chip that a faithful copy has to reproduce.

You need the `circt-examples` gem to [run the examples](../installation/getting-started.md#run-the-examples), but no compiler.

<a id="trace-an-absolute-jump-and-a-store"></a>

## Load a value and store it

This program has two instructions. The first loads 42 into the accumulator, the register A. The second stores it at address `$0400`. The dollar sign marks a hexadecimal number.

<a id="read-the-bytes-in-order"></a>

| Address | Byte | Meaning |
| --- | --- | --- |
| `$8000` | `A9` | Load the next byte into A |
| `$8001` | `2A` | The value, which is 42 in decimal |
| `$8002` | `8D` | Store A at the address that follows |
| `$8003` | `00` | Low byte of the address |
| `$8004` | `04` | High byte of the address |

The 6502 keeps the low byte of an address first, so `00 04` means `$0400`. Save this as `store.rb` and run `ruby store.rb`.

```ruby
require 'circt/examples/mos6502'

cpu = CIRCT::Examples::MOS6502::Harness.new
program = [0xa9, 0x2a, 0x8d, 0x00, 0x04]
cpu.load_program(program, 0x8000)
cpu.pc = 0x8000
cpu.step
raise 'load' unless cpu.a == 42 && cpu.pc == 0x8002
cpu.step
raise 'store' unless cpu.read_mem(0x0400) == 42 && cpu.pc == 0x8005
puts format('A = %d, $0400 = %d, next PC $%04X', cpu.a, cpu.read_mem(0x0400), cpu.pc)
```

```text
A = 42, $0400 = 42, next PC $8005
```

The [harness](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-mos6502/lib/circt/examples/mos6502/hdl/harness.rb) supplies memory and a clock. `step` runs one whole instruction, while `clock_cycle` advances a single clock if you want to see the bus in more detail.

## Jump to a fixed address

A jump changes the program counter, so that the next instruction comes from somewhere else. In an absolute jump, the two bytes after the instruction are the target address. Step through it and watch the processor read the instruction and then the two address bytes. The program counter changes last.

<div data-lab="mos6502" data-preset="absolute"><a hidden href="https://circt.io/embed/v1/index.html?demo=mos6502&view=inspect&preset=absolute">Open this circuit on circt.io</a></div>

<a id="indirect-jmp-at-a-page-boundary"></a>

## Jump through a pointer

An **indirect** jump goes one step further. The two bytes in the instruction are the address of a *pointer*, and the pointer holds the target. The processor reads the pointer's low byte, then its high byte from the next address.

This is where the quirk appears. Memory is divided into pages of 256 bytes. If the pointer's low byte is the last byte of a page, the original 6502 reads the high byte from the **start of the same page**, not from the start of the next one.

<div data-lab="mos6502"><a hidden href="https://circt.io/embed/v1/index.html?demo=mos6502&view=inspect">Open this circuit on circt.io</a></div>

In the simulator, compare a pointer at `$12FE` with one at `$12FF`.

| Pointer | Low byte comes from | High byte comes from | Jumps to |
| --- | --- | --- | --- |
| `$12FE` | `$12FE`, which holds `$34` | `$12FF`, which holds `$56` | `$5634` |
| `$12FF` | `$12FF`, which holds `$56` | `$1200`, which holds `$78` | `$7856` |

A processor without the quirk would read `$1300` in the second case. That address holds `$9A`, so the jump would go to `$9A56`.

When you follow this in the trace, remember that the processor puts an address on the bus before the clock edge and has the data after it. By then the bus may already show the next address, so the simulator displays both `addr` and `nextAddr`.

<a id="reproduce-both-targets-locally"></a>

## Test both jumps in Ruby

This program puts a different byte at each of the four addresses, so the jump target shows exactly which ones were read. Save it as `jump.rb` and run `ruby jump.rb`.

```ruby
require 'circt/examples/mos6502'

{ 0xfe => 0x5634, 0xff => 0x7856 }.each do |lo, expected|
  cpu = CIRCT::Examples::MOS6502::Harness.new
  cpu.load_program([0x6c, lo, 0x12], 0x8000)
  bytes = { 0x12fe => 0x34, 0x12ff => 0x56, 0x1200 => 0x78, 0x1300 => 0x9a }
  bytes.each { |address, byte| cpu.write_mem(address, byte) }
  cpu.pc = 0x8000
  cpu.step
  puts format('pointer $12%02X, next PC $%04X', lo, cpu.pc)
  raise 'jump target mismatch' unless cpu.pc == expected
end
```

```text
pointer $12FE, next PC $5634
pointer $12FF, next PC $7856
```

Each case starts with a new harness, so nothing is left over from the one before.

<a id="cpu-and-harness-interfaces"></a>

## Explore further

- The [processor's source code](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-mos6502/lib/circt/examples/mos6502/hdl/cpu.rb) connects a decoder, address generator, control unit, arithmetic unit and registers.
- A longer demo program also uses the indirect jump. Its [indexed read](https://circt.io/embed/v1/index.html?demo=mos6502&view=inspect&preset=checksum&checkpoint=indexed) at clock 23 does cross into the next page correctly, so you can compare it with the [jump](https://circt.io/embed/v1/index.html?demo=mos6502&view=inspect&preset=checksum&checkpoint=dispatch) at clock 96.
- The [6502 book](https://circt.io/books/mos-6502/) builds a 6502 and explains [this mistake](https://circt.io/books/mos-6502/pointers-and-a-famous-mistake/).
- You can [open the 6502 in the full simulator](https://circt.io/simulator/?runner=mos6502), or see it at work in the [Apple II](./apple-ii-system.md), where `$0400` is the first character on the screen.
- In the workspace, `bundle exec circt examples mos6502 --demo` runs a demo.

That last command uses an emulator, which reproduces the instructions but not the hardware. Add `--mode ruby` for the Ruby hardware, or `--mode ir` or `--mode verilog` for compiled versions. The `netlist` mode isn't available from the command line yet.

**Reference** · [MOS 6502 reference](../reference/mos-6502.md)
