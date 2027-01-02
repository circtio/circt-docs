---
title: "Technical reference"
tags:
  - reference
---

Look up details here: a method, a pin, a command option or the exact timing of a part. If you want to learn how to do something, start with the [guides](../index.md). If you meet a word you don't know, see the [glossary](./glossary.md).

## Ruby and components

| Page | What you find there |
| --- | --- |
| [Ruby DSL reference](./ruby-dsl.md) | Everything you can write in a component: ports, widths, logic, registers and connections |
| [Chisel 7.17 compatibility](./chisel-compatibility.md) | Typed Ruby entry points, target support and executable checks |
| [Component behavior](./components.md) | What each library component does, and when |
| [Pins of the library components](../components/index.md) | Names and widths of all inputs and outputs |
| [Ruby packages](../installation/ruby-sdk.md#what-each-package-provides) | What to `require` |
| [Test vectors](../basics/testing-with-rspec.md#write-vectors-for-clocked-circuits) | How tests set inputs, move the clock and compare results |
| [Glossary](./glossary.md) | Short explanations of technical terms |

<a id="compiler-and-runtime"></a>

## Compiler and simulation

| Page | What you find there |
| --- | --- |
| [Compiler API](./compiler.md) | Compiling Ruby, [FIRRTL](./compiler.md#compile-firrtl) or MLIR from a program, and error messages |
| [Importing HDL as Ruby](./import.md) | Supported language features, and what to do about the others |
| [Import and export formats](./export.md) | Options for Verilog, FIRRTL and netlists |
| [Simulation API](./simulation.md) | Methods to run a circuit, and the differences between engines |
| [Gate netlists and simulation](./gate-level.md) | The netlist format, and running many tests at once |
| [Simulation performance](./performance.md) | Choosing an engine and running benchmarks |
| [Past benchmark results](./benchmark-results.md) | Earlier measurements |

## Tools and debugging

| Page | What you find there |
| --- | --- |
| [Command-line reference](./cli.md) | All commands and options |
| [Debugging API](./debugging.md) | Watching signals, breakpoints and recordings |
| [Diagram and schematic formats](./diagrams.md) | Drawing a circuit, and the file formats |
| [Web simulator reference](./web-simulator.md) | Controls, included systems and commands |
| [How the web simulator works](./web-simulator-internals.md) | For developers of the simulator, and for hosting your own copy |
| [Embedded circuits](../tools/embedding.md#control-a-circuit-from-javascript) | Controlling an embedded circuit from a web page |

## Processors and systems

[Run historical hardware](./historical-systems.md) covers twelve systems from the PDP-1 to the PlayStation, including four open demo ROMs and a front-panel programming exercise.

The [T2, A2O and BOOM examples](./processor-examples.md) cover thread selection, out-of-order completion, branch recovery and cycle-by-cycle comparisons with the original hardware.
The [NVIDIA NVDLA guide](../showcase/nvdla.md) traces a handwritten digit through five INT8 convolutions and the resulting AXI writes.

| System | Reference | Introduction | Book |
| --- | --- | --- | --- |
| CPU8 | [CPU8 reference](./cpu8.md) | [Guide](../showcase/8bit-cpu.md) | [Volume 2](https://circt.io/books/cpu8/) |
| MOS 6502 | [MOS 6502 reference](./mos-6502.md) | [Guide](../showcase/building-a-6502.md) | [Volume 3](https://circt.io/books/mos-6502/) |
| Apple II | [Apple II reference](./apple-ii.md) | [Guide](../showcase/apple-ii-system.md) | [Volume 4](https://circt.io/books/apple-ii/) |
| Game Boy | [Game Boy reference](./game-boy.md), [display and sound](./game-boy-display-and-sound.md), [cartridges](./game-boy-cartridges.md), [in the browser](./web-simulator-game-boy.md) | [Guide](../showcase/game-boy-implementation.md) | [Volume 5](https://circt.io/books/game-boy/) |
| RISC-V | [RISC-V reference](./risc-v.md), [devices and operating systems](./risc-v-systems.md) | [Guide](../showcase/risc-v-rv32i.md) | [Volume 6](https://circt.io/books/risc-v-linux/) |

For systems that were imported from other projects, see [AO486](../showcase/ao486.md), [SPARC64](../showcase/sparc64.md), [OpenSPARC T1](../showcase/open-sparc-t1.md) and [riscv-mini](../showcase/riscv-mini.md).
