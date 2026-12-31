---
title: "CLI options and board runners"
tags:
  - reference
  - cli
---

Use the `circt` executable from the [Ruby SDK](../installation/ruby-sdk.md) for component inspection. Use `bundle exec circt` in the [development workspace](../installation/dev-environment.md) for the board scripts, guest images and import tools. A bundle selects the SDK versions from the workspace.

```sh
bundle exec circt --version
bundle exec circt --help
bundle exec circt tui --list
bundle exec circt examples riscv --help
```

Each command accepts `--help`. Board import options have a second level, for example `bundle exec circt examples gameboy import --help`. The [CLI guide](../tools/cli.md) gives short invocations. The rest of this page uses command names relative to `bundle exec circt`.

## Command index

| Command | Inputs and results |
| --- | --- |
| [`tui`](#terminal-debugger) | Probe a Ruby component in the terminal. |
| [`diagram`](./diagrams.md#cli-output-and-paths) | Draw a component, hierarchy, instance netlist or synthesized gate graph. Choose a single file or a catalog build. |
| [`export`](./export.md#single-and-batch-exports) | Emit Verilog or [FIRRTL](./export.md#firrtl-export) for a class, configured instance or library. |
| [`import`](./export.md#import-modes-and-outputs) | Read [source structure](./import.md) into editable Ruby, or lower to MLIR and inspect the [report](./export.md#import-report). |
| [`gates`](#gate-batches) | Count gates and state elements or serialize the selected gate netlists. |
| [`examples`](#runner-modes) | Run a system or import its [reference hardware](#reference-imports). |
| [`disk`](#disk-images) | Extract Apple II sectors, convert a disk image or capture memory after boot. |
| [`generate`, `clean`, `regenerate`, `hygiene`](#generated-files-and-cleanup) | Manage generated artifacts and check the checkout. |

### Editable source imports

```sh
bundle exec circt import --mode verilog --source-aware --top Echo \
  --input Echo.sv --parameter WIDTH=12 --out build/echo
bundle exec circt import --mode firrtl --top Core \
  --input Core.fir --out build/core
```

The first command matches Slang declarations to the CIRCT Moore hierarchy.
Set `CIRCT_SLANG_PYTHON` to the interpreter containing `pyslang==10.0.0`.
The second command reads elaborated FIRRTL or CHIRRTL directly from a file.
See [the import guide](./import.md) for the example inputs and supported constructs.

## Component references

A path such as `arithmetic/alu_16bit` calls a configured factory. A class such as `CIRCT::HDL::ALU` uses the class defaults. This distinction matters when comparing widths. The same class can appear more than once in the catalog. For example, `sequential/register_8bit` and `sequential/register_16bit` bind the width to 8 and 16 respectively.

Join a category and a name with `/`. This table covers the factories in `tui --list` with the CPU8 example installed. Check the [component interfaces](./components.md) for ports and the [factory definitions](https://github.com/circtio/circt-rb/blob/main/gems/circt-cli/lib/rhdl/cli/config.rb) for parameter bindings. The diagram batch and gate synthesis have their own subsets.

| Category | Names |
| --- | --- |
| `gates` | `and_gate`, `and_gate_3input`, `bitwise_and`, `bitwise_not`, `bitwise_or`, `bitwise_xor`, `buffer`, `nand_gate`, `nor_gate`, `not_gate`, `or_gate`, `tristate_buffer`, `xnor_gate`, `xor_gate` |
| `sequential` | `counter`, `d_flipflop`, `d_flipflop_async`, `jk_flipflop`, `program_counter`, `register_16bit`, `register_8bit`, `register_load`, `shift_register`, `sr_flipflop`, `sr_latch`, `stack_pointer`, `t_flipflop` |
| `arithmetic` | `addsub`, `alu_16bit`, `alu_8bit`, `comparator`, `divider`, `full_adder`, `half_adder`, `incdec`, `multiplier`, `ripple_carry_adder`, `subtractor` |
| `combinational` | `barrel_shifter`, `bit_reverse`, `decoder_2to4`, `decoder_3to8`, `demux2`, `demux4`, `encoder_4to2`, `encoder_8to3`, `lzcount`, `mux2`, `mux4`, `mux8`, `popcount`, `sign_extend`, `zero_detect`, `zero_extend` |
| `memory` | `dual_port_ram`, `fifo`, `ram`, `ram_64k`, `register_file`, `rom`, `stack` |
| `cpu` | `accumulator`, `cpu`, `instruction_decoder`. Requires `circt-cpu8`. Use the [CPU8 harness](./cpu8.md) to run a program. |

Verify the constructed interface before choosing stimulus. In the current catalog, the factory named `gates/and_gate_3input` still exposes only `a0` and `a1`, and `memory/ram_64k` still exposes an eight-bit `addr`. The library fixes these pins in its declarations. See [scalar gates](./components.md#scalar-gates) and [parameter handling](./components.md#parameters-and-fixed-widths) for alternatives.

<!-- test:compiled -->
```ruby
require 'circt/cli'

%w[sequential/register_16bit gates/and_gate_3input memory/ram_64k].each do |path|
  component = CIRCT::CLI::Config.create_component(path)
  p [path, component.inputs.transform_values(&:width)]
end
```

## Terminal debugger

```sh
bundle exec circt tui sequential/counter --signals clk,rst,en,up,load,d,q
```

`--list` prints installed factories and exits. Without it, supply one component. `--signals all` is the default. Use `inputs`, `outputs` or comma-separated local port names. The launcher silently skips unknown names. Use `q` in the selector even when the panel displays `counter.q`.

The parser accepts `--format auto`, `binary`, `hex`, `decimal` or `signed`. The current [launcher](https://github.com/circtio/circt-rb/blob/main/gems/circt-cli/lib/rhdl/cli/tasks/tui_task.rb) passes only the signal selection to the display. Supplying a format has no display effect here.

The standalone launcher attaches wire probes. Named commands and scheduled stimulus require a component registered with the debug simulator. See [terminal controls](./debugging.md#terminal-controls) for the interactive keys, command syntax, breakpoint behavior and a registered circuit.

## Gate batches

The gate batch lowers the configured synthesis catalog. Use [single-design lowering](./export.md#gate-netlist-export) when you need a specific top or output path.

| Invocation | Effect |
| --- | --- |
| `gates` or `gates --export` | Write `export/gates/<category>/<name>.json` and a text summary beside it. Includes CPU and decoder entries when available. |
| `gates --stats` | Print per-component gate, DFF and net counts ordered by descending gate count. Totals include the gates and DFFs of successful lowerings. |
| `gates --simcpu` | Write four JSON files under `export/gates/cpu/`. `pc` is a 16-bit program counter, `acc` an 8-bit register, `alu` an 8-bit ALU and `decoder` the CPU8 instruction decoder. |
| `gates --clean` | Remove the complete `export/gates/` tree. |

Options select a single action in priority order, starting with cleanup, then statistics, then the CPU subset, then the full batch. Inspect `ERROR` lines and the exported count. The task catches individual lowering failures and can exit successfully after reporting errors. [Gate evaluation](./gate-level.md) requires the selected native runtime. File generation requires the compiler.

## Runner modes

The syntax is `examples BOARD [options] [program]`. A board can include several simulation models. `--mode` or `-m` selects the model. `--sim` selects an engine where the model supports it. CLI spellings `interpret`, `jit` and `compile` correspond to Ruby backend symbols `:interpreter`, `:jit` and `:compiler`. See [execution backends](./performance.md#execution-backends) for startup and measurement costs.

| Board | Default | Additional paths and restrictions |
| --- | --- | --- |
| [`mos6502`](#mos-6502) | `isa`, native if available with Ruby fallback | `ruby`, `ir` and `verilog`. The parser accepts `netlist`, but the runner raises an unimplemented-mode error. |
| [`apple2`](#apple-ii) | `ruby` | `ir`, `netlist`, `verilog`, `circt`. The legacy `hdl` mode chooses IR with a native `--sim` and Ruby otherwise. |
| [`gameboy`](#game-boy) | `ir` with `compile` | `ruby`, `verilog`, `circt`. Source flags select the RTL used for the latter two modes. |
| [`riscv`](#risc-v) | `ir` with `compile` and `--core single` | `ruby`, `verilog`, `circt`. The [runner](https://github.com/circtio/circt-workspace/blob/main/examples/riscv/utilities/runners/headless_runner.rb) warns and runs IR for `netlist`. Verilator and Arcilator force the single-cycle core. |
| [`ao486`](#ao486) | `ir` with `compile` | `verilog`, `circt`. Use the [import commands](#reference-imports) for regeneration and comparison. |
| `sparc64` | [Import](#reference-imports) | See the [SPARC64 guide](../showcase/sparc64.md) for execution directly from the checked-in Ruby. |
| `sparc-t1` | [Sun chip8](../showcase/open-sparc-t1.md) | Use `verify` for regeneration and `compare --out DIR` for the two Verilator builds and Sun programs. |
| `sparc-t2` | [Two thread groups](./processor-examples.md#opensparc-t2) | Run the Ruby picker with `demo`. Use `compare --system --out DIR` to check all eight strands. |
| `a2o` | [POWER completion tags](./processor-examples.md#ibm-a2o) | Use `check` for tag arithmetic and `compare --system --out DIR` for the LiteX system. |
| `boom` | [Branch recovery](./processor-examples.md#sonicboom) | Use `demo` to step the rename hardware and `compare --system --out DIR` to run the RV64 tile. |
| `riscv-mini` | [Chisel import](../showcase/riscv-mini.md) | Use `check` to regenerate or `verify --suite isa --backend all` to compare both elaborations. |

`verilog` selects Verilator. `circt` as a **mode** selects Arcilator. Native IR and gate paths default to `compile`. When measuring throughput, distinguish clock cycles from a runner's instruction steps. `--speed` or `-s` sets the amount of work per frame or chunk. `--debug` or `-d` enables the board's debug display.

### MOS 6502

`examples mos6502 --demo` starts the built-in program. In ISA mode the runner supports `--sim native` and `--sim ruby`. The [6502 runner](https://github.com/circtio/circt-workspace/blob/main/examples/mos6502/bin/mos6502) also accepts a positional program file.

| Option | Scope |
| --- | --- |
| `--address ADDR`, `--entry ADDR` | Program load address, default `0800`, and entry point, defaulting to that address. Both are hexadecimal. |
| `--rom FILE`, `--rom-address ADDR` | Load a ROM at a specified hexadecimal base. `--appleiigo` selects the example ROM. |
| `--disk FILE`, `--disk2 FILE` | Attach drive 1 and drive 2 images. |
| `--hires`, `--hires-width N`, `--init-hires` | Enable the renderer, set its terminal width and initialize the high-resolution soft switches. |
| `--green`, `--no-audio` | Select the green display or disable audio. |
| `--build`, `--run`, `--clean` | Build the mini monitor at `F800`, optionally run it, or remove `export/roms/`. The builder requires `examples/mos6502/software/roms/mini_monitor.asm`, which is absent from the current checkout. Use `--demo` without that source. |

### Apple II

`examples apple2 --demo` runs the built-in workload. Choose `--mode ir --sim jit` for a native run. Use `--sub-cycles 14` for the full clock subdivision. Reducing this value changes the timing model and can change peripheral behavior. Keep it fixed when comparing [Apple II](./apple-ii.md) traces.

| Option | Scope |
| --- | --- |
| `--rom FILE`, `--appleiigo` | Supply a ROM or select the AppleIIGo ROM from the examples tree. |
| `--address ADDR`, `--pc ADDR` | Hexadecimal program load address, default `0800`, and initial program counter. |
| `--memdump FILE`, `--disk FILE` | Restore RAM beginning at `0000` or attach a disk to the controller. |
| `--hires`, `--color`, `--hires-width N` | Enable graphics, select NTSC artifact colors or override terminal width. Color implies high resolution. |
| `--green`, `--audio` | Select a green display or enable speaker output. |

Both 6502 launchers recognize `--karateka` for a preloaded memory image when available. External software and firmware must be available locally.

### Game Boy

```sh
bundle exec circt examples gameboy --demo --mode ruby --headless --cycles 64
```

This bounded run prints the final PC, accumulator and cycle count. For a longer run, pass a local cartridge file or `--demo`. `--pop` selects the runner's named cartridge fixture when available. `--speed` defaults to 1,000 cycles per frame. `--color` is the default renderer. `--braille`, `--lcd-width N`, `--green` and `--audio` control presentation. Use `--no-debug` to hide the CPU view.

`--source DIR` selects the handwritten or imported tree. `--top NAME` selects an imported runtime component, default `Gameboy`. For imported Verilator or Arcilator runs choose at most one source flag.

| Flag | What runs |
| --- | --- |
| `--use-staged-source` | Staged import input, the default for imported RTL runs. |
| `--use-normalized-source` | Verilog generated from the intermediate representation. |
| `--use-rhdl-source` | A fresh export of the Ruby top. |

Keep the source selection, top and cycle count with a trace. A staged run and a freshly exported run exercise different steps of the [Game Boy](./game-boy.md) import pipeline.

### RISC-V

Select one positional binary, `--xv6` or `--linux`. `--core single` and `--core pipeline` select the implementation. `--headless --cycles N` runs a bounded chunk and emits the selected console. With `--headless` alone, the cycle count defaults to `--speed`. Use decimal or `0x`-prefixed addresses.

| Input | Options and defaults |
| --- | --- |
| Binary | `--address ADDR` defaults to zero. `--pc ADDR` chooses the initial PC. |
| Text or serial output | `--io mmap` uses `--mmap-start 0`, `--mmap-width 80`, `--mmap-height 24` and `--mmap-stride 80`. `--io uart` selects serial output. |
| `--xv6` | Forces UART. `--kernel FILE` and `--fs FILE` default to `xv6_kernel.bin` and `xv6_fs.img`. The default initial PC is `0x80000000`. |
| `--linux` | Forces UART. `--kernel FILE`, `--initramfs FILE` and `--dtb FILE` default to `linux_kernel.bin`, `linux_initramfs.cpio` and `linux_virt.dtb`. |
| Linux placement | `--kernel-addr 0x80400000`, `--initramfs-addr 0x84000000` and `--dtb-addr 0x87f00000` are the default load addresses. |

Guest files resolve under `examples/riscv/software/bin/`. Use a [RISC-V runner](./risc-v.md) with the required memory and device support for a guest OS. A short successful run can stop before the first UART byte.

### AO486

In the workspace, `examples ao486 system` builds and runs the [full HDL board](../showcase/ao486.md#boot-the-board) with native Verilator. The build combines the CPU compiled from Ruby with MiSTer's HDL peripherals. It needs the [pinned compiler](../installation/dev-environment.md#install-the-pinned-compiler), the `examples/ao486/reference` checkout and GHDL. It boots the supplied MS-DOS 6.22 floppy from reset. Use `--cycles N` to limit system clocks or `--benchmark` to report boot milestones and check two commands. For a baseline with the original Quartus CPU, run `bundle exec circt examples ao486 system --reference-cpu --benchmark`. Use `--software DIR` to select a local tree with the same ROM and disk layout. Add `--pgo` to train an optimized build with the selected firmware. This requires Clang, its profiling runtime and the matching `llvm-profdata`.

`examples ao486 --dos` boots the CPU runner with the bundled firmware and MS-DOS 6.22 disk. Use `--bios` alone to load the firmware without DOS. Explicit `--dos-disk1 FILE` and `--dos-disk2 FILE` override the default disk selection and populate floppy slots 0 and 1. `--hdd [FILE]` mounts a hard disk image, defaulting to `fs.img`. The host supplies disk, timer interrupts and I/O ports. Keyboard input reaches the BIOS service and controller port `60h` through a shared queue. Consuming a key through either interface removes it.

The full board and all three CPU backends send a single Backspace during the bundled DOS startup wait. `--no-startup-key` preserves the wait. A key that you type before the shortcut cancels it for that boot.

For the CPU runner, specify `--headless --cycles N` for a bounded test. With `-m verilog` or `-m circt`, the CPU and its PC devices run together in native batches. With no cycle or speed limit the launcher can wait for the DOS prompt to stabilize between chunks. Use `--debug` to inspect guest state. See [AO486 parity](../showcase/ao486.md#interpret-a-parity-result) for the verification boundary.

## Reference imports

The [T2, A2O and BOOM examples](./processor-examples.md) share the commands
`demo`, `source`, `import`, `verify`, `check`, `export`, `run`, `compare` and `replay`.
Use `--system` on `import`, `verify`, `export` or `compare` to select the complete
processor. Reuse a trusted comparison with `replay --build DIR --out NEW_DIR`.
Add `--sweep` to run the extended input set on both existing binaries.

`examples BOARD import` is a board-specific wrapper for source discovery, translation and generation. Initialize the matching reference submodule first. For instance, a Game Boy import uses the following paths.

```sh
git submodule update --init --recursive -- examples/gameboy/reference
bundle exec circt examples gameboy import --out build/gameboy \
  --workspace build/gameboy-work --keep-workspace
```

**Use a separate output directory for regeneration.** `--workspace DIR` names the intermediate directory and `--keep-workspace` retains staged sources. Verilog source imports for AO486, SPARC64 and OpenSPARC T1 require `pyslang==10.0.0` in the interpreter selected by `CIRCT_SLANG_PYTHON`. Running the generated Ruby requires only the [compiler and simulation tools](../installation/dev-environment.md) for your chosen backend.

| Board | Input and output | Options and guardrails |
| --- | --- | --- |
| `gameboy` | Requires `--out DIR`. The source top is `gb` in `reference/rtl/gb.v`. | `--reference-root DIR`, `--qip FILE` and `--top-file FILE` override discovery. `--strategy mixed` is the supported strategy. Strict checks default on. `--auto-stub-modules` opts into substitutions for disabled savestate and extra-sprite paths. |
| `ao486` | Requires `--out DIR`. Defaults to `ao486` in `reference/rtl/ao486/ao486.v`. | `--source FILE` selects a source path. `--report FILE` copies the report, which is included in the output. `import --top system` attempts to translate the entire FPGA project to Ruby. It requires explicit `--model NAME=FILE` bindings and still fails strict import. Use `examples ao486 system` to run the mixed-language board. |
| `sparc64` | The default `s1_top` is the two-core processor and bridge. `--top W1` adds the interconnect. Defaults to `examples/sparc64/import/TOP`. Set `--out DIR` for another directory. | `--reference-root DIR` and `--top-file FILE` override inputs. Fast boot is enabled by default. `--no-fast-boot` retains the original reset timing. `--clean` replaces only an earlier import of the same top. The tracked `raised/` trees are protected. |

`examples ao486 parity` compares the CPU against staged Verilator RTL. `examples ao486 verify` also checks import and regeneration. From a workspace checkout, run `bundle exec ruby packages/circt-workspace/verify_imports.rb` to regenerate AO486, both SPARC64 profiles and the full OpenSPARC T1 in temporary directories and check every file.

`examples sparc-t1 import --out DIR` creates a separate chip8 tree. Use `examples sparc-t1 export --input DIR --out BUILD` to translate that tree to FIRRTL, HW MLIR and SystemVerilog. The whole-chip comparisons use `build --out DIR` followed by `replay --build DIR --out RUNS`. Add `--diagnostic red_pcr_pic:chip8_mini` for the one-strand counter check or `--diagnostic tso_fs8cvs:chip8` for the 32-strand program. These two run by default. Use `--diagnostic red_tlb:chip8_mini` for a longer test of all 64 entries in both TLBs. For signed integer conversions, pass `--diagnostic fitod_rnd_near:chip8_full --diagnostic fitos_rnd_near:chip8_full`. Both `compare` and `replay` accept multiple targets in order. A clean comparison assembles all selected programs before compiling the chip. Rebuild after changing Ruby.

## Disk images

`disk ACTION [options] FILE` accepts Apple II images. Extractors expect exactly 143,360 bytes, composed of 35 tracks, 16 sectors per track and 256 bytes per sector. Use a separate `--output FILE` ending in lowercase `.bin`. Default paths come from replacing a `.dsk` suffix. Other input extensions can leave the input and output paths identical. The memory dump also replaces a `.bin` suffix when creating its metadata file.

| Action | Result |
| --- | --- |
| `info` | Print file size, format information, boot-sector details and available volume metadata. |
| `boot` | Extract track 0, sector 0. The result contains 256 bytes. |
| `tracks` | Copy complete tracks, defaulting to tracks 0 through 2 inclusive for 12,288 bytes. |
| `convert` | Reorder sectors into a fixed-size memory window. Defaults to tracks 0 through 34 and the inclusive hexadecimal range `0800` through `BFFF`, or 47,104 bytes. Excess input is truncated and unused output bytes stay zero. |
| `memdump` | Boot with `--rom FILE` and write memory plus `_meta.txt` holding the PC, registers, cycle count and video state. Default range `0000` through `BFFF`. `--max-cycles` defaults to 200,000,000. Boot checks occur in batches of 100,000 steps. |

`--start-track` and `--end-track` are inclusive for `tracks` and `convert`. Both use DOS 3.3 sector ordering unless `--prodos` is given. `--base-addr` and `--end-addr` are hexadecimal for `convert` and `memdump`. A conversion creates a byte sequence. A dump captures guest state after execution. To start a dump at the recorded address, supply `--memdump` and `--pc` to the Apple II runner.

## Generated files and cleanup

`generate` runs the batch diagrams and Verilog export. `clean` runs the diagram, Verilog, FIRRTL and gate cleanup tasks. `regenerate` runs cleanup before generation. A fresh generation does **not** repopulate `export/gates/`. Run `gates --export` separately if needed.

The [cleanup task](https://github.com/circtio/circt-rb/blob/main/gems/circt-cli/lib/rhdl/cli/tasks/generate_task.rb) also has a development path when the workspace's native build task is loaded. That path can clear native builds, local Verilator and Arcilator directories, `.hdl_build`, `web/dist`, `web/build` outputs, `web/test-results`, `tmp` and `.tmp`. Keep inputs and saved experiments outside generated directories.

`hygiene` checks repository submodules, ignore rules, tracked temporary files and shared symlinks. See [verification](../tools/verification.md) for scoped build and test commands.

## Environment variables

| Variable | Applies to |
| --- | --- |
| `CIRCT_WORKSPACE_ROOT` | Base for configured outputs. Defaults to the detected development checkout or the caller's working directory for an installed SDK. |
| `CIRCT_EXAMPLES_ROOT` | Directory containing `apple2/`, `gameboy/` and peer projects. Defaults to `examples/` under the workspace root. |
| `RHDL_DUMP_NETLIST=1` | Save each lowering to [`tmp/netlists/`](./export.md#gate-netlist-export) relative to the working directory. |
| `RHDL_BENCH_LANES`, `RHDL_BENCH_CYCLES` | Set lane and cycle counts for the [gate benchmark](./performance.md#benchmarks), defaulting to 64 and 100,000. These settings apply to that Rake task. |
