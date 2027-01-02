---
title: "Command-line reference"
tags:
  - reference
  - cli
---

This page lists every `circt` command and its options. For the common ones with examples, see the [Command-line guide](../tools/cli.md).

Run the commands with `bundle exec circt` in the [workspace](../installation/dev-environment.md), which includes the example systems, their software and the import tools. If you installed only the [Ruby SDK](../installation/ruby-sdk.md), use plain `circt`. You can then look at components, but most of the rest isn't available.

```sh
bundle exec circt --version
bundle exec circt --help
bundle exec circt tui --list
bundle exec circt examples riscv --help
```

Every command accepts `--help`, including the ones inside others, such as `bundle exec circt examples gameboy import --help`. From here on, this page leaves out `bundle exec circt` when it mentions a command in the text.

<a id="command-index"></a>

## Commands

| Command | What it does |
| --- | --- |
| [`tui`](#terminal-debugger) | Shows a component in the terminal debugger |
| [`diagram`](./diagrams.md#draw-from-the-command-line) | Draws a component |
| [`export`](./export.md#export-from-the-command-line) | Converts components to Verilog or FIRRTL |
| [`import`](./export.md#import-from-the-command-line) | Converts Verilog, VHDL, FIRRTL or MLIR to Ruby |
| [`gates`](#count-or-save-gates) | Counts the gates in the library components, or saves them as netlists |
| [`examples`](#run-an-example-system) | Runs an example system, or [imports its original hardware](#import-an-examples-original-hardware) |
| [`disk`](#disk-images) | Works with Apple II disk images |
| [`generate`, `clean`, `regenerate`, `hygiene`](#generated-files-and-cleanup) | Create, delete and check generated files |

<a id="editable-source-imports"></a>

### Import source code as Ruby

```sh
bundle exec circt import --mode verilog --source-aware --top Echo \
  --input Echo.sv --parameter WIDTH=12 --out build/echo
bundle exec circt import --mode firrtl --top Core \
  --input Core.fir --out build/core
```

The first command reads SystemVerilog and keeps the parameter `WIDTH` adjustable where it can. It needs the Python package `pyslang==10.0.0`, and `CIRCT_SLANG_PYTHON` must name the Python that has it. The second reads FIRRTL. [Importing HDL as Ruby](./import.md) has the example files, the setup and the supported features.

<a id="component-references"></a>

## Component names

Commands that work on a component accept either of these:

- **A path** such as `arithmetic/alu_16bit`, made of a category and a name from the table below. Paths come with a size. `sequential/register_8bit` and `sequential/register_16bit` are the same class with different widths.
- **A Ruby class** such as `CIRCT::HDL::ALU`, which uses the default sizes.

The table lists everything that `tui --list` shows when the CPU8 example is installed. The [source code](https://github.com/circtio/circt-rb/blob/main/gems/circt-cli/lib/rhdl/cli/config.rb) defines the size of each.

| Category | Names |
| --- | --- |
| `gates` | `and_gate`, `and_gate_3input`, `bitwise_and`, `bitwise_not`, `bitwise_or`, `bitwise_xor`, `buffer`, `nand_gate`, `nor_gate`, `not_gate`, `or_gate`, `tristate_buffer`, `xnor_gate`, `xor_gate` |
| `sequential` | `counter`, `d_flipflop`, `d_flipflop_async`, `jk_flipflop`, `program_counter`, `register_16bit`, `register_8bit`, `register_load`, `shift_register`, `sr_flipflop`, `sr_latch`, `stack_pointer`, `t_flipflop` |
| `arithmetic` | `addsub`, `alu_16bit`, `alu_8bit`, `comparator`, `divider`, `full_adder`, `half_adder`, `incdec`, `multiplier`, `ripple_carry_adder`, `subtractor` |
| `combinational` | `barrel_shifter`, `bit_reverse`, `decoder_2to4`, `decoder_3to8`, `demux2`, `demux4`, `encoder_4to2`, `encoder_8to3`, `lzcount`, `mux2`, `mux4`, `mux8`, `popcount`, `sign_extend`, `zero_detect`, `zero_extend` |
| `memory` | `dual_port_ram`, `fifo`, `ram`, `ram_64k`, `register_file`, `rom`, `stack` |
| `cpu` | `accumulator`, `cpu`, `instruction_decoder`. These need the `circt-cpu8` gem. To run a program, use the [CPU8 harness](./cpu8.md). |

> [!WARNING]
> Two names are misleading. `gates/and_gate_3input` has only two inputs, and `memory/ram_64k` stores only 256 bytes. For more inputs or memory, see [Single-bit gates](./components.md#single-bit-gates) and [Parameters and fixed widths](./components.md#parameters-and-fixed-widths).

This program prints the real width of each input.

<!-- test:compiled -->
```ruby
require 'circt/cli'

%w[sequential/register_16bit gates/and_gate_3input memory/ram_64k].each do |path|
  component = CIRCT::CLI::Config.create_component(path)
  widths = component.inputs.map { |name, wire| "#{name}:#{wire.width}" }
  puts "#{path} #{widths.join(' ')}"
end
```

```text
sequential/register_16bit d:16 clk:1 rst:1 en:1
gates/and_gate_3input a0:1 a1:1
memory/ram_64k clk:1 we:1 addr:8 din:8
```

## Terminal debugger

```sh
bundle exec circt tui sequential/counter --signals clk,rst,en,up,load,d,q
```

This opens a component in the [terminal debugger](./debugging.md#terminal-controls), which has a page of its own for keys and commands. Opened this way, it shows the signals but doesn't run a clock.

| Option | What it does |
| --- | --- |
| `--list` | Lists the components you can open, then exits |
| `--signals` | Chooses the signals to show: `all` (the default), `inputs`, `outputs` or a list of names separated by commas. Write `q` and not `counter.q`. |
| `--format` | Accepts `auto`, `binary`, `hex`, `decimal` or `signed`, but currently has no effect |

> [!NOTE]
> A misspelled name in `--signals` is skipped without a message.

<a id="gate-batches"></a>

## Count or save gates

`gates` converts a [fixed list of library components](./gate-level.md#gate-counts-for-the-library) to gates. To convert a design of your own, see [Create a netlist](./export.md#create-a-netlist). Both need the compiler.

| Command | What it does |
| --- | --- |
| `gates` or `gates --export` | Writes a netlist and a text summary for each component to `export/gates/<category>/` |
| `gates --stats` | Prints the number of gates, flip-flops and connections in each, with the largest first |
| `gates --simcpu` | Writes the four main parts of an eight-bit processor to `export/gates/cpu/`: program counter, accumulator, ALU and decoder |
| `gates --clean` | Deletes `export/gates/` completely |

Give only one of these options at a time.

> [!WARNING]
> This command can report success even if some components failed. In a script, search its output for `ERROR` and check the number of files. Don't rely on the exit status.

<a id="runner-modes"></a>

## Run an example system

The form of the command is `examples SYSTEM [options] [program]`. Most systems can run in more than one way:

- `--mode` or `-m` chooses the kind of simulation. `verilog` means Verilator and `circt` means Arcilator. `ir` means the native engines.
- `--sim` then chooses between the native engines: `interpret`, `jit` or `compile`. Note that the Ruby API calls these `:interpreter`, `:jit` and `:compiler`.

[Simulation performance](./performance.md#choose-an-engine) helps you choose. Two more options work with most systems: `--speed` or `-s` sets how much work is done between screen updates, and `--debug` or `-d` shows the state of the processor.

| System | Default | Other modes and limits |
| --- | --- | --- |
| [`mos6502`](#mos-6502) | `isa`, which emulates instructions without simulating hardware | `ruby`, `ir`, `verilog`. `netlist` is accepted but stops with an error. |
| [`apple2`](#apple-ii) | `ruby` | `ir`, `netlist`, `verilog`, `circt`. `hdl` is an old name that chooses `ir` or `ruby` for you. |
| [`gameboy`](#game-boy) | `ir` with `compile` | `ruby`, `verilog`, `circt` |
| [`riscv`](#risc-v) | `ir` with `compile` and `--core single` | `ruby`, `verilog`, `circt`. The last two always use the single-cycle core. `netlist` prints a warning and runs `ir`. |
| [`ao486`](#ao486) | `ir` with `compile` | `verilog`, `circt` |
| `sparc64` | Only [imports](#import-an-examples-original-hardware) | To run it, see the [SPARC64 guide](../showcase/sparc64.md) |
| `sparc-t1` | See the [OpenSPARC T1 guide](../showcase/open-sparc-t1.md) | `verify` generates it again, and `compare --out DIR` compares it with the original |
| `sparc-t2` | [Two thread groups](./processor-examples.md#opensparc-t2) | Run the Ruby picker with `demo`. Use `compare --system --out DIR` to check all eight strands. |
| `a2o` | [POWER completion tags](./processor-examples.md#ibm-a2o) | Use `check` for tag arithmetic and `compare --system --out DIR` for the LiteX system. |
| `boom` | [Branch recovery](./processor-examples.md#sonicboom) | Use `demo` to step the rename hardware and `compare --system --out DIR` to run the RV64 tile. |
| `nvdla` | [MNIST digit recognition](../showcase/nvdla.md) | Use `demo` for the CNN with an editable MAC in the final layer or `compare --system --out DIR` for the complete accelerator. |
| `riscv-mini` | See the [riscv-mini guide](../showcase/riscv-mini.md) | `check` generates it again, and `verify --suite isa --backend all` compares both versions |

The [historical systems](./historical-systems.md) use the following IDs.

| Examples | Actions |
| --- | --- |
| `atari2600`, `amiga`, `psx`, `snes` | `demo --png FILE` saves a frame. `--rom FILE` replaces the built-in cartridge or boot ROM. |
| `apollo`, `cray1`, `pdp1`, `i4004`, `pdp11`, `hp35`, `altair8800`, `ym2151` | `demo` prints the sampled pins. The PDP-1 accepts `--png FILE`. The YM2151 accepts `--wav FILE`. |

Use `--input WORD` for switch settings, `--cycles N` for a clock budget or
`--panel FILE` to save raw output. Use `build` for native Verilator or
`check` to compare it with the WebAssembly model. On boards with a
downloadable program, `build --rom-only` assembles it separately.

### MOS 6502

`examples mos6502 --demo` starts the built-in program. To run your own, give the file at the end. In the default `isa` mode, `--sim` can be `native` or `ruby`. All addresses are hexadecimal.

| Option | What it does |
| --- | --- |
| `--address ADDR` | Loads the program at this address. The default is `0800`. |
| `--entry ADDR` | Starts at this address. The default is the address where the program was loaded. |
| `--rom FILE`, `--rom-address ADDR` | Load a ROM at an address |
| `--appleiigo` | Uses the example ROM |
| `--karateka` | Loads a game that has already been started, if you have the file |
| `--disk FILE`, `--disk2 FILE` | Insert disks in drives 1 and 2 |
| `--hires`, `--hires-width N` | Show high-resolution graphics, and set their width in the terminal |
| `--init-hires` | Turns on high-resolution mode at the start |
| `--green`, `--no-audio` | Use a green screen, or turn the sound off |
| `--build`, `--run`, `--clean` | Build a small monitor program, run it, or delete `export/roms/` |

`--build` needs `examples/mos6502/software/roms/mini_monitor.asm`, which isn't in the workspace at the moment.

### Apple II

`examples apple2 --demo` runs the built-in program. The default Ruby mode is slow, so add `--mode ir --sim jit` for longer runs.

| Option | What it does |
| --- | --- |
| `--rom FILE`, `--appleiigo` | Use your own ROM, or the AppleIIGo ROM from the examples |
| `--address ADDR` | Loads the program at this hexadecimal address. The default is `0800`. |
| `--pc ADDR` | Starts at this hexadecimal address |
| `--memdump FILE` | Fills memory from a saved file, beginning at address `0000` |
| `--karateka` | Loads a game that has already been started, if you have the file |
| `--disk FILE` | Inserts a disk |
| `--hires`, `--hires-width N` | Show high-resolution graphics, and set their width in the terminal |
| `--color` | Shows the colors of an NTSC television. This also turns on high resolution. |
| `--green`, `--audio` | Use a green screen, or turn the sound on |
| `--sub-cycles N` | Sets how many steps of the main clock are simulated for each processor cycle. 14 is accurate. |

A lower `--sub-cycles` is faster but less accurate, and devices such as the disk may behave differently. Use the same value for both runs when you compare [Apple II](./apple-ii.md) results.

### Game Boy

```sh
bundle exec circt examples gameboy --demo --mode ruby --headless --cycles 64
```

This runs 64 cycles without a display and prints the final state of the processor. For a real run, leave out `--headless` and `--cycles`, and give a cartridge file or `--demo`.

| Option | What it does |
| --- | --- |
| `--demo`, `--pop` | Run the built-in demo, or the game file that the tests use, if you have it |
| `--color` | Shows the screen in color. This is the default. |
| `--braille`, `--green`, `--lcd-width N` | Draw with braille characters, use green, or set the width in the terminal |
| `--audio`, `--no-debug` | Turn the sound on, or hide the state of the processor |
| `--source DIR` | Uses the hardware in this directory, which can be handwritten or imported |
| `--top NAME` | Chooses the main component of imported hardware. The default is `Gameboy`. |

If you run *imported* hardware on Verilator or Arcilator, you can also choose at which step of the [import](./game-boy.md) to take it. Use only one of these.

| Option | What runs |
| --- | --- |
| `--use-staged-source` (default) | The original source, prepared for import |
| `--use-normalized-source` | Verilog written from the compiler's internal form |
| `--use-rhdl-source` | Verilog exported again from the Ruby code |

### RISC-V

Give one program: a binary file, `--xv6` or `--linux`. Write addresses in decimal, or in hexadecimal with `0x`.

| Option | What it does | Default |
| --- | --- | --- |
| `--core` | `single` for the single-cycle processor or `pipeline` for the five-stage one | `single` |
| `--headless --cycles N` | Runs `N` cycles without a display, then prints the output | `--speed` cycles |
| `--address ADDR`, `--pc ADDR` | Where to load a binary, and where to start | `0` |
| `--io uart` or `--io mmap` | Shows serial output, or treats an area of memory as a text screen. Both operating systems always use `uart`. | `mmap` |
| `--mmap-start`, `--mmap-width`, `--mmap-height`, `--mmap-stride` | Position and size of that text screen | `0`, `80`, `24`, `80` |

The files for the operating systems are in `examples/riscv/software/bin/`. You can replace them with your own.

| Option | xv6 | Linux |
| --- | --- | --- |
| `--kernel FILE` | `xv6_kernel.bin` | `linux_kernel.bin` |
| `--fs FILE` | `xv6_fs.img` | – |
| `--initramfs FILE` | – | `linux_initramfs.cpio` |
| `--dtb FILE` | – | `linux_virt.dtb` |
| `--kernel-addr` | – | `0x80400000` |
| `--initramfs-addr` | – | `0x84000000` |
| `--dtb-addr` | – | `0x87f00000` |

Starting an operating system takes millions of cycles. A short run can finish successfully before anything is printed. See [RISC-V devices and operating systems](./risc-v-systems.md#boot-an-operating-system).

### AO486

There are two ways to run it, and both can start MS-DOS 6.22.

**The processor alone.** `examples ao486 --dos` simulates only the processor in hardware. Your computer plays the part of the disk, timer and keyboard.

| Option | What it does |
| --- | --- |
| `--dos` | Starts DOS from the supplied disk |
| `--bios` | Loads only the firmware |
| `--dos-disk1 FILE`, `--dos-disk2 FILE` | Insert your own floppy disks |
| `--hdd [FILE]` | Adds a hard disk. The default file is `fs.img`. |
| `--headless --cycles N` | Stops after a number of cycles |

**The whole board.** `examples ao486 system` also simulates the original peripherals, using Verilator. It needs the [compiler](../installation/dev-environment.md#install-the-compiler), GHDL and the `examples/ao486/reference` submodule. See [Boot DOS in your browser](../showcase/ao486.md#boot-dos-in-your-browser).

| Option | What it does |
| --- | --- |
| `--cycles N` | Stops after a number of clock cycles |
| `--benchmark` | Reports how long each step of the startup takes, and checks two DOS commands |
| `--reference-cpu` | Uses the original processor instead of the one compiled from Ruby, for comparison |
| `--software DIR` | Uses ROMs and disks from another directory with the same layout |
| `--pgo` | Makes a faster build by first measuring a test run. Needs Clang with its profiling library, and `llvm-profdata`. |

To save time, both send one Backspace while DOS is waiting for a key at startup. `--no-startup-key` turns this off, and so does pressing a key yourself.

<a id="reference-imports"></a>

## Import an example's original hardware

Several examples are generated from existing hardware projects. `examples SYSTEM import` generates them again. First download the original source, which is a Git submodule. This example does it for the Game Boy.

```sh
git submodule update --init --recursive -- examples/gameboy/reference
bundle exec circt examples gameboy import --out build/gameboy \
  --workspace build/gameboy-work --keep-workspace
```

> [!NOTE]
> Write to a new directory and compare it with the existing files, so that you don't overwrite the version that comes with the workspace.

These options work with the imports in this section.

| Option | What it does |
| --- | --- |
| `--out DIR` | Chooses where to write the Ruby files |
| `--workspace DIR` | Chooses where to put temporary files |
| `--keep-workspace` | Keeps the temporary files, so that you can look into a problem |

AO486, SPARC64 and OpenSPARC T1 also need the Python package `pyslang==10.0.0`. See [the setup](./import.md#verilog-and-systemverilog). You don't need it to run the generated code.

### Import the Game Boy

This reads the module `gb` from `reference/rtl/gb.v`. `--out` is required.

| Option | What it does |
| --- | --- |
| `--reference-root DIR`, `--qip FILE`, `--top-file FILE` | Use another copy of the source, project file or main file |
| `--strategy mixed` | The only supported strategy |
| `--auto-stub-modules` | Replaces two features that aren't used, saved states and extra sprites, with empty modules |

### Import AO486

This reads the processor from `reference/rtl/ao486/ao486.v`. `--out` is required.

| Option | What it does |
| --- | --- |
| `--source FILE` | Reads another source file |
| `--report FILE` | Saves a second copy of the import report |
| `--top system` | Tries to import the whole board. This doesn't succeed yet. To run the whole board, use `examples ao486 system`. |

`examples ao486 parity` compares the processor with the original. `examples ao486 verify` does that and also repeats the import.

### Import SPARC64

This writes to `examples/sparc64/import/` unless you give `--out`.

| Option | What it does |
| --- | --- |
| `--top s1_top` (default) | Imports the two processor cores |
| `--top W1` | Also imports the interconnect |
| `--reference-root DIR`, `--top-file FILE` | Use another copy of the source or main file |
| `--no-fast-boot` | Keeps the original, slower reset |
| `--clean` | Replaces an earlier import of the same `--top`. It never touches the versions that come with the workspace. |

### Import and compare OpenSPARC T1

| Command after `examples sparc-t1` | What it does |
| --- | --- |
| `import --out DIR` | Generates the Ruby files |
| `export --input DIR --out BUILD` | Converts them to FIRRTL, MLIR and SystemVerilog |
| `build --out DIR` | Builds simulators for the original and the Ruby version. Build again after changing the Ruby code. |
| `replay --build DIR --out RUNS` | Runs Sun's test programs on both |
| `compare --out DIR` | Builds and runs in one step |

Both `compare` and `replay` accept `--diagnostic NAME`, as often as you like, to choose the test programs.

| `--diagnostic` | What it tests |
| --- | --- |
| `red_pcr_pic:chip8_mini` | Performance counters, on one thread. Runs by default. |
| `tso_fs8cvs:chip8` | Memory ordering with 32 threads. Runs by default. |
| `red_tlb:chip8_mini` | All 64 entries of both address translation tables. This one takes longer. |
| `fitod_rnd_near:chip8_full`, `fitos_rnd_near:chip8_full` | Conversion of signed integers to floating point |

### Import and compare T2, A2O, BOOM and NVDLA

The [T2, A2O and BOOM examples](./processor-examples.md) and
[NVDLA](../showcase/nvdla.md) share the commands
`demo`, `source`, `import`, `verify`, `check`, `export`, `run`, `compare` and `replay`.
Use `--system` on `import`, `verify`, `export` or `compare` to select the complete
design. Reuse a trusted comparison with `replay --build DIR --out NEW_DIR`.
Add `--sweep` to run the extended input set on both existing binaries.

### Check all the imports

`bundle exec ruby packages/circt-workspace/verify_imports.rb` imports AO486, both versions of SPARC64 and OpenSPARC T1 into temporary directories, and compares every file with the ones in the workspace.

## Disk images

`disk ACTION [options] FILE` works with Apple II disk images of exactly 143,360 bytes, which is 35 tracks of 16 sectors with 256 bytes each.

> [!WARNING]
> Always give `--output FILE`, with a name ending in `.bin`. Without it, the name is made by replacing `.dsk` in the name of the input. If your file has a different extension, the output can have the same name and overwrite your disk image.

| Action | What it does |
| --- | --- |
| `info` | Shows the format, size and boot sector |
| `boot` | Extracts the boot sector, which is 256 bytes |
| `tracks` | Copies whole tracks. The default is tracks 0 to 2. |
| `convert` | Arranges the disk's contents as they would appear in memory, from `0800` to `BFFF` unless you choose another range |
| `memdump` | Starts the computer from the disk, then saves its memory and a `_meta.txt` file with the registers and video mode. Needs `--rom FILE`. |

| Option | Used by | What it does |
| --- | --- | --- |
| `--start-track N`, `--end-track N` | `tracks`, `convert` | First and last track to read |
| `--prodos` | `tracks`, `convert` | Uses the sector order of ProDOS instead of DOS 3.3 |
| `--base-addr ADDR`, `--end-addr ADDR` | `convert`, `memdump` | First and last address to write, in hexadecimal |
| `--max-cycles N` | `memdump` | Stops waiting for the disk to start after this many cycles. The default is 200,000,000. |

To continue from a saved memory file, pass it to `examples apple2` with `--memdump`, and use `--pc` for the address in `_meta.txt`.

## Generated files and cleanup

| Command | What it does |
| --- | --- |
| `generate` | Draws all diagrams and exports Verilog for all components |
| `clean` | Deletes generated diagrams, Verilog, FIRRTL and gates |
| `regenerate` | Runs `clean`, then `generate`. This deletes the gate files but doesn't create them again. Use `gates --export` for that. |
| `hygiene` | Checks submodules, ignored files, symlinks and temporary files that were committed by mistake |

> [!CAUTION]
> In the workspace, `clean` and `regenerate` can delete much more than exported files. Move anything you want to keep out of these places first:
>
> - `tmp` and `.tmp`
> - `.hdl_build`, and the local Verilator and Arcilator directories
> - `web/dist`, the outputs in `web/build`, and `web/test-results`
> - the native engines, which you then have to build again

For building and testing single parts, see [Regression and compatibility tests](../tools/verification.md).

## Environment variables

| Variable | What it does |
| --- | --- |
| `CIRCT_WORKSPACE_ROOT` | Sets the directory for output files. The default is the workspace, or the current directory if you installed only the SDK. |
| `CIRCT_EXAMPLES_ROOT` | Sets the directory that contains `apple2/`, `gameboy/` and the other examples. The default is `examples/` in the workspace. |
| `CIRCT_SLANG_PYTHON` | Names the Python program that has `pyslang`, for [importing SystemVerilog](./import.md#verilog-and-systemverilog) |
| `RHDL_DUMP_NETLIST=1` | Saves every netlist to [`tmp/netlists/`](./export.md#create-a-netlist) in the current directory |
| `RHDL_BENCH_LANES`, `RHDL_BENCH_CYCLES` | Set the size of the [gate benchmark](./performance.md#run-the-benchmarks). The defaults are 64 and 100,000. |

Some names begin with `RHDL` because that was the [project's earlier name](../introduction/migration.md).
