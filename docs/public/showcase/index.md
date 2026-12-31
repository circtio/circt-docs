---
title: "Example systems"
tags:
  - showcase
  - examples
---

Explore complete processors, computers and accelerators in the simulator. Each guide picks a behavior to watch and shows how to check it in Ruby.

If you are new to processors, start with [CPU8](./8bit-cpu.md), the smallest one. To see how a processor finds its next instruction, read [Boxes Full of Instructions](https://circt.io/books/digital-logic/boxes-full-of-instructions/).

<a id="handwritten-ruby-designs"></a>

## Written in Ruby

The [source code](https://github.com/circtio/circt-rb-examples) of these five designs is Ruby from top to bottom. There is also a book about each one that builds a machine like it from the beginning.

| System | What the guide shows | Book |
| --- | --- | --- |
| [CPU8](./8bit-cpu.md) | How an addition moves from the arithmetic unit into memory | [From Digital Logic to an 8-bit CPU](https://circt.io/books/cpu8/) |
| [MOS 6502](./building-a-6502.md) | A quirk in how the original chip jumps between memory pages | [From an 8-bit CPU to the MOS 6502](https://circt.io/books/mos-6502/) |
| [Apple II](./apple-ii-system.md) | How the processor and the display share memory, and what happens when you press a key | [From the 6502 to an Apple II](https://circt.io/books/apple-ii/) |
| [Game Boy](./game-boy-implementation.md) | How bytes become pixels, and how a button wakes the processor | [From the Apple II to a Game Boy](https://circt.io/books/game-boy/) |
| [RISC-V](./risc-v-rv32i.md) | Branches, pipelines, virtual memory and booting an operating system | [From the Game Boy to Linux on RISC-V](https://circt.io/books/risc-v-linux/) |

You can load a single board with the [Ruby SDK](../installation/ruby-sdk.md#install-the-example-boards), or run one in the [browser simulator](../simulation/browser-simulation.md). Clock numbers in these guides belong to the program being shown, so they won't match a different program on the same board.

<a id="imported-reference-designs"></a>

## Imported from other projects

These designs were written in Verilog or Chisel, imported, and turned into Ruby that you can edit. Tests compare each one with its original.

- [AO486](./ao486.md) is a 486 computer that boots MS-DOS.
- [SPARC64](./sparc64.md) has two processor cores that share memory.
- [OpenSPARC T1](./open-sparc-t1.md) is Sun's complete chip, with eight cores and 32 hardware threads.
- [OpenSPARC T2, IBM A2O and SonicBOOM](../reference/processor-examples.md) follow an instruction from thread selection or register renaming through a guest program's final stores.
- [NVIDIA NVDLA](./nvdla.md) applies a 3 × 3 filter to an image. Pick one pixel and check the signed arithmetic behind it.
- [riscv-mini](./riscv-mini.md) is a small RISC-V core that was written in Chisel.

To import a design of your own, see [Import Verilog and VHDL](../synthesis/legacy-ip-integration.md).

**Reference** · [Processors and systems](../reference/index.md#processors-and-systems)
