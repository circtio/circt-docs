---
title: "Systems and processors"
tags:
  - showcase
  - examples
---

The [Ruby examples](https://github.com/circtio/circt-rb-examples) include five handwritten processor and system designs. Each guide isolates a hardware behavior with a browser trace and a local Ruby test. The accompanying books follow longer programs through the same designs. Clock counts belong to the program named in each trace.

For the logic behind instruction fetch, start with [Digital logic and the program counter](https://circt.io/blog/series/foundations/). At the [address sum](https://circt.io/blog/full-adder/#machine), CPU8 adds a two-byte instruction length to `$FFFE`. Compare `pc_next` with `pc_out` at clocks 3 and 4 to see when the register captures the wrapped address.

## Handwritten Ruby designs

| System | Guide | Program in the book |
| --- | --- | --- |
| [CPU8](./8bit-cpu.md) | Instruction timing and memory writeback | [Checksum and Mandelbrot renderer](https://circt.io/blog/series/cpu8/) |
| [MOS 6502](./building-a-6502.md) | Indirect jump at a page boundary | [Checksum subroutine and bubble sort](https://circt.io/blog/series/mos-6502/) |
| [Apple II](./apple-ii-system.md) | Text RAM, keyboard strobe and character ROM | [Keyboard echo and two-line terminal](https://circt.io/blog/series/apple-ii/) |
| [Game Boy](./game-boy-implementation.md) | Tile data, LCD output and joypad wake-up | [Joypad-controlled palette and VBlank handler](https://circt.io/blog/series/game-boy/) |
| [RISC-V](./risc-v-rv32i.md) | Branches, pipeline hazards, address translation and guest boot | [UART echo and the xv6 shell](https://circt.io/blog/series/risc-v/) |

Each chapter opens at a named checkpoint. Change an input to replay the program, select a signal on the schematic to inspect its waveform, then use **Restore** to recover the opening inputs, time and probes. Load an individual board with the [Ruby SDK](../installation/ruby-sdk.md) or open a precompiled model in the [browser simulator](../simulation/browser-simulation.md).

## Imported reference designs

- [AO486](./ao486.md) boots MS-DOS on an HDL board and compares the editable x86 CPU with the original RTL.
- [SPARC64](./sparc64.md) runs two physical cores and the W1 interconnect from one editable hierarchy.
- [OpenSPARC T1](./open-sparc-t1.md) runs Sun's chip8 verification targets on eight cores with 32 hardware threads.
- [OpenSPARC T2, IBM A2O and SonicBOOM](../reference/processor-examples.md) follow an instruction from thread selection or register renaming through a guest program's final stores.
- [riscv-mini](./riscv-mini.md) follows a register write through two elaborated Chisel implementations of the same three-stage RISC-V core.

The [HDL import guide](../synthesis/legacy-ip-integration.md) covers module verification and Ruby generation. Compare imported behavior with the reference on a specified workload.

**Reference** · [Processors and systems](../reference/index.md#processors-and-systems)
