---
title: "Technical reference"
tags:
  - reference
---

Use these pages to check a pin, a clock edge, a command option or a compiler boundary. For a first circuit, start with the [register guide](../installation/first-circuit.md). For complete programs running on the hardware, see the [engineering books](https://circt.io/blog/).

## Ruby and components

| Reference | What it specifies |
| --- | --- |
| [Ruby hardware DSL](./ruby-dsl.md) | Port declarations, widths, expressions, state, structural wiring and aggregate interfaces |
| [Component behavior](./components.md) | Selection, arithmetic, storage and timing rules for the library |
| [Pin tables](../components/index.md) | Input and output names and default widths for every library part |
| [SDK entry points](../installation/ruby-sdk.md#ruby-entry-points) | Packages to load in a Ruby program, including board-specific dependencies |
| [Test vectors](../basics/testing-with-rspec.md#vector-fields-and-clock-semantics) | Input retention, edge timing, expected values and assertion failures |

## Compiler and runtime

| Reference | What it specifies |
| --- | --- |
| [Compiler API](./compiler.md) | Inputs, [FIRRTL compilation](./compiler.md#compile-firrtl), top selection, verified designs, emitter contracts, diagnostics and source maps |
| [Import and regeneration](./import.md) | Source preparation, profiles, reports and conversion to editable Ruby |
| [HDL export](./export.md) | Verilog and FIRRTL options, hierarchy, module names and output files |
| [Simulation](./simulation.md) | Backend capabilities, state updates and execution order |
| [Gate-level execution](./gate-level.md) | Lowering, primitive nets, storage, lane packing and verification |
| [Performance](./performance.md) | Choosing a backend and separating build cost from execution time |

## Tools and debugging

| Reference | What it specifies |
| --- | --- |
| [Command line](./cli.md) | Component selection, commands, flags and runner arguments |
| [Ruby debugger](./debugging.md) | Probes, watches, breakpoints and waveform capture |
| [Diagrams](./diagrams.md) | Hierarchy, netlists, rendering options and output formats |
| [Web simulator](./web-simulator.md) | Runners, controls, state, traces and worker behavior |
| [Embed API](../tools/embedding.md#host-controls-and-events) | Element attributes, control messages, event payloads and trace exports |

## Processors and systems

The [T2, A2O and BOOM examples](./processor-examples.md) cover strand selection,
out-of-order completion, branch recovery and cycle-by-cycle comparison with RTL.

| Hardware | Implementation reference | Program walkthrough |
| --- | --- | --- |
| CPU8 | [Instruction encoding and memory](./cpu8.md) | [Checksum and display](https://circt.io/blog/series/cpu8/) |
| MOS 6502 | [Core, addressing and bus cycles](./mos-6502.md) | [Subroutines and sorting](https://circt.io/blog/series/mos-6502/) |
| Apple II | [Memory, video and devices](./apple-ii.md) | [Keyboard to display](https://circt.io/blog/series/apple-ii/) |
| Game Boy | [SM83, cartridge bus and peripherals](./game-boy.md) | [Tile data to LCD](https://circt.io/blog/series/game-boy/) |
| RISC-V | [RV32 cores, ISA and platform](./risc-v.md) | [Serial I/O and xv6](https://circt.io/blog/series/risc-v/) |

For imported designs, see [AO486](../showcase/ao486.md), [SPARC64](../showcase/sparc64.md), [OpenSPARC T1](../showcase/open-sparc-t1.md) and [Chisel riscv-mini](../showcase/riscv-mini.md). Each guide identifies the source preparation, top module and checks for that design.
