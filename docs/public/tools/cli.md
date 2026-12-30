---
title: "Command-line guide"
tags:
  - tools
  - cli
---

The `circt` command inspects components, exports designs and starts the example systems. This page covers the commands you are most likely to need. The [command-line reference](../reference/cli.md) lists every option.

Run commands from the [workspace](../installation/dev-environment.md) root. For the options of any command, use `bundle exec circt <command> --help`.

<a id="component-inspection-and-code-generation"></a>

## Inspect and convert components

Several of these commands ask for a component. You can give a class name such as `CIRCT::HDL::Counter`, or a path from the list that `tui --list` prints, such as `sequential/counter`. Put `bundle exec circt` in front of each command below.

| Command | What it does |
| --- | --- |
| `tui --list` | Lists the available components |
| `tui sequential/counter --signals outputs` | Opens the [terminal debugger](./debugging.md#step-through-a-circuit-in-the-terminal). `--signals` accepts `all`, `inputs`, `outputs` or a list of names. |
| `diagram CIRCT::HDL::ALU --level component --format svg --out build/diagrams` | Draws a component. See [Diagrams](./diagrams.md) for other views. |
| `export --lang verilog --top Acc --out build/hdl CIRCT::HDL::Counter` | [Exports Verilog](../synthesis/verilog-export.md). Use `--all --scope lib` to export the whole library. |
| `export --lang firrtl --out build/hdl arithmetic/alu_16bit` | Exports [FIRRTL](../reference/export.md#export-firrtl) |
| `import --mode verilog --input build/hdl/Acc.v --top Acc --out build/import --no-raise` | [Imports Verilog](../synthesis/legacy-ip-integration.md) and checks it. Leave out `--no-raise` to generate Ruby as well. |
| `gates --stats` | Counts the [gates and flip-flops](../synthesis/gate-synthesis.md) in each component |
| `generate` | Creates diagrams and exports together |
| `clean`, `regenerate` | Deletes generated files, or deletes and rebuilds them |
| `hygiene` | Checks submodules, ignore rules, tracked temporary files and shared links |

> [!WARNING]
> `clean` and `regenerate` delete whole output directories. If you have edited anything in a generated directory, copy it elsewhere first.

To build a native simulation engine, use the separate `circt-native` command. For example, `bundle exec circt-native build rust interpreter` builds the native interpreter, and `gates` in place of `rust` builds the gate simulator. Replace `interpreter` with `jit`, `compiler` or `all` for other engines. Build an engine before you start the Ruby program that uses it.

<a id="system-runners"></a>

## Run the example systems

Add `--help` to any of these to see its options.

| After `bundle exec circt` | What it runs |
| --- | --- |
| `examples mos6502 --demo` | [MOS 6502 processor](../showcase/building-a-6502.md), as an instruction-level emulator |
| `examples mos6502 --demo --mode ruby` | The same, using the Ruby hardware model |
| `examples apple2 --demo` | [Apple II](../showcase/apple-ii-system.md). If you load your own program, check the [reset vector](../reference/apple-ii.md#load-and-start-a-program). |
| `examples gameboy --demo` | [Game Boy](../showcase/game-boy-implementation.md). Add a filename to load a cartridge. |
| `examples riscv --xv6` | [RISC-V](../showcase/risc-v-rv32i.md#boot-an-operating-system) running the xv6 operating system |
| `examples ao486 import --out build/ao486` | Imports [AO486](../showcase/ao486.md) |
| `examples sparc64 import` | Imports [SPARC64](../showcase/sparc64.md) |

Notice the difference between the first two rows. An emulator reproduces what each instruction does without simulating the hardware, so its timing can't be compared with a hardware model.

[CPU8](../showcase/8bit-cpu.md) has no `examples` command. Its guide contains a Ruby program that you run directly.

## Work with Apple II disk images

To see what is on a disk image, run `bundle exec circt disk info path/to/disk.dsk`.

| Operation | What it does |
| --- | --- |
| `convert` | Converts an image to binary. Give the destination with `--output`, and add `--prodos` for a ProDOS disk. |
| `boot` | Extracts the boot sector |
| `tracks` | Extracts the tracks from `--start-track` to `--end-track` |
| `memdump` | Boots the disk with a `--rom` file and saves a range of memory, from `--base-addr` to `--end-addr` in hexadecimal. Limit the run with `--max-cycles`. |

> [!WARNING]
> The output path can be the same as the input path, in which case the original image is overwritten. Always choose a different output file.

The commands for running tests are in [Regression and compatibility tests](./verification.md). The terminal inside the [browser simulator](../simulation/browser-simulation.md) has its own, separate set of commands.

**Reference** · [Command-line reference](../reference/cli.md)
