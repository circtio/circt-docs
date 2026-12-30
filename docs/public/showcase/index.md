---
title: "Example systems"
tags:
  - showcase
  - examples
---

These are complete processors and computers built with the toolkit. Each guide picks one or two interesting behaviors, shows them in a simulator you can control, and then tests them in a short Ruby program.

If you are new to processors, start with [CPU8](./8bit-cpu.md), the smallest one. To see how a processor finds its next instruction, read [Digital logic and the program counter](https://circt.io/blog/series/foundations/).

<a id="handwritten-ruby-designs"></a>

## Written in Ruby

The [source code](https://github.com/circtio/circt-rb-examples) of these five designs is Ruby from top to bottom. Each one also has a series of articles that follows a longer program.

| System | What the guide shows | Program in the series |
| --- | --- | --- |
| [CPU8](./8bit-cpu.md) | How an addition moves from the arithmetic unit into memory | [Checksum and Mandelbrot drawing](https://circt.io/blog/series/cpu8/) |
| [MOS 6502](./building-a-6502.md) | A quirk in how the original chip jumps between memory pages | [Checksum and bubble sort](https://circt.io/blog/series/mos-6502/) |
| [Apple II](./apple-ii-system.md) | How the processor and the display share memory, and what happens when you press a key | [Keyboard echo and a two-line terminal](https://circt.io/blog/series/apple-ii/) |
| [Game Boy](./game-boy-implementation.md) | How bytes become pixels, and how a button wakes the processor | [Changing the palette with the joypad](https://circt.io/blog/series/game-boy/) |
| [RISC-V](./risc-v-rv32i.md) | Branches, pipelines, virtual memory and booting an operating system | [Serial echo and the xv6 shell](https://circt.io/blog/series/risc-v/) |

You can load a single board with the [Ruby SDK](../installation/ruby-sdk.md#install-the-example-boards), or run one in the [browser simulator](../simulation/browser-simulation.md). Clock numbers in these guides belong to the program being shown, so they won't match a different program on the same board.

<a id="imported-reference-designs"></a>

## Imported from other projects

These designs were written in Verilog or Chisel, imported, and turned into Ruby that you can edit. Tests compare each one with its original.

- [AO486](./ao486.md) is a 486 computer that boots MS-DOS.
- [SPARC64](./sparc64.md) has two processor cores that share memory.
- [OpenSPARC T1](./open-sparc-t1.md) is Sun's complete chip, with eight cores and 32 hardware threads.
- [riscv-mini](./riscv-mini.md) is a small RISC-V core that was written in Chisel.

To import a design of your own, see [Import Verilog and VHDL](../synthesis/legacy-ip-integration.md).

**Reference** · [Processors and systems](../reference/index.md#processors-and-systems)
