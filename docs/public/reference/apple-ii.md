---
title: "Apple II reference"
tags:
  - reference
  - apple2
  - ruby
---

This page describes the [Apple II model](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/apple2.rb): its pins, memory map, display, keyboard and disk drive. To see it run first, read [Apple II system](../showcase/apple-ii-system.md) or the [series of articles](https://circt.io/blog/series/apple-ii/).

There are two Apple II models in the workspace. Most of this page is about the first.

| Model | What it is | Use it for |
| --- | --- | --- |
| The board | The complete computer as a circuit | Studying or testing the hardware |
| The [software bus](#the-software-bus) | A 6502 with devices written in ordinary Ruby | Testing programs |

They differ in timing, keyboard, memory and disk, so results from one don't always apply to the other.

<a id="board-interface"></a>

## Pins

Load the example with `require 'circt/examples/apple2'`. `CIRCT::Examples::Apple2::Apple2` contains the processor, video, keyboard, speaker and disk controller. Your program supplies the memory and the input.

| Pin | Direction and width | Meaning |
| --- | --- | --- |
| `clk_14m`, `flash_clk` | In, 1 each | The main clock, nominally 14.31818 MHz, and a slow clock for flashing characters |
| `reset`, `pause` | In, 1 each | Reset, active when 1, and a way to stop only the processor |
| `ram_addr`, `ram_we`, `d` | Out, 16, 1 and 8 | Memory address, write enable and the byte to write |
| `ram_do`, `pd` | In, 8 each | The byte read from memory, and the byte from an expansion card |
| `video`, `color_line`, `hbl`, `vbl` | Out, 1 each | The current pixel, whether color is on, and the gaps between lines and between pictures |
| `ps2_clk`, `ps2_data` | In, 1 each | Keyboard. Keep both at 1 while nothing is sent. |
| `read_key`, `speaker` | Out, 1 each | The program has read a key, and the state of the speaker |
| `gameport` | In, 8 | Buttons and paddles |
| `pdl_strobe`, `stb`, `an` | Out, 1, 1 and 4 | Signals for paddles and other devices |
| `io_select`, `device_select` | Out, 8 each | Which expansion slot is being used |
| `clk_2m`, `pre_phase_zero` | Out, 1 each | Timing signals for devices |
| `pc_debug`, `opcode_debug` | Out, 16 and 8 | Program counter and current instruction |
| `a_debug`, `x_debug`, `y_debug`, `s_debug`, `p_debug` | Out, 8 each | The other registers |

The board has a [6502 of its own](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/cpu6502.rb), which isn't the one in the [MOS 6502 reference](mos-6502.md). Among other things, its `we` output is **1** for a write, while the `rw` output of the other processor is **0** for a write.

<a id="clock-phases-and-memory-arbitration"></a>

### How processor and display share the memory

There is only one memory, and both the processor and the display need it all the time. They take turns within each processor cycle. The signal `phi0` says whose turn it is.

| `phi0` | Who uses the memory |
| ---: | --- |
| 1 | The processor. It may also write. |
| 0 | The display, which only reads |

If you connect your own memory, note the following:

- Write only if `ram_we` is 1 *and* the address belongs to RAM. The board doesn't check the address for you.
- The processor reads both RAM and ROM through `ram_do`. If you fill only the ROM inside the board, the processor reads zeros at reset.
- `pause` stops the processor but not the clock or the display.

The [Ruby runner](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/ruby_runner.rb#L149-L226) shows how to do this, step by step. The package also includes a 48 KiB [RAM component](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/ram.rb).

## Memory map

| Addresses | Size | Use |
| --- | --- | --- |
| `$0000–$00FF` | 256 B | Zero page |
| `$0100–$01FF` | 256 B | Stack |
| `$0200–$03FF` | 512 B | RAM |
| `$0400–$07FF` | 1 KiB | Text and low-resolution graphics, page 1 |
| `$0800–$0BFF` | 1 KiB | Text and low-resolution graphics, page 2. Programs are also loaded here by default. |
| `$0C00–$1FFF` | 5 KiB | RAM |
| `$2000–$3FFF` | 8 KiB | High-resolution graphics, page 1 |
| `$4000–$5FFF` | 8 KiB | High-resolution graphics, page 2 |
| `$6000–$BFFF` | 24 KiB | RAM |
| `$C000–$C0FF` | 256 B | Keyboard, display settings, speaker and devices |
| `$C100–$C7FF` | 7 × 256 B | ROM of the expansion cards. The disk is in slot 6, at `$C600`. |
| `$C800–$CFFF` | 2 KiB | Expansion card data |
| `$D000–$FFFF` | 12 KiB | Firmware |

The last six bytes hold three addresses, low byte first: `$FFFA` for NMI, `$FFFC` for reset and `$FFFE` for IRQ and BRK.

The model has no extra memory behind the ROM (a "language card"), and no 80-column card, cassette or clock.

<a id="reset-and-program-loading"></a>

## Load and start a program

After a reset, the processor reads its starting address from `$FFFC`, which is in ROM. So you have to supply a ROM that contains the address of your program.

> [!WARNING]
> In Ruby mode, `write`, `setup_reset_vector` and the loader for the demo can't change the ROM. If PC starts at 0, check the two bytes in your ROM image first. `$FFFC` is at position `0x2ffc` in an image that begins at `$D000`.

This program puts the letter A on the screen twice. The two addresses are next to each other, but the letters appear eight rows apart, because of the unusual [screen layout](#text-and-low-resolution). Run it in the [workspace](../installation/getting-started.md#get-the-workspace), or set `CIRCT_WORKSPACE` to its location.

```ruby
require 'circt/examples/apple2'
root = ENV.fetch('CIRCT_WORKSPACE', Dir.pwd)
require File.join(root, 'examples/apple2/utilities/runners/ruby_runner')

board = CIRCT::Examples::Apple2::RubyRunner.new
rom = Array.new(0x3000, 0xea)
rom[0x2ffc, 2] = [0x00, 0x08]
program = [0xa9, 0xc1,        # Load the display byte for A
           0x8d, 0x27, 0x04,  # Store at $0427
           0x8d, 0x28, 0x04,  # Store at $0428
           0x4c, 0x08, 0x08]  # Loop at $0808
board.load_rom(rom, base_addr: 0xd000)
board.load_ram(program, base_addr: 0x0800)
board.reset
board.run_steps(12)
raise 'RAM' unless [board.read(0x427), board.read(0x428)] == [0xc1, 0xc1]
screen = board.read_screen
raise 'layout' unless screen[0][39] == 'A' && screen[8][0] == 'A'
state = board.cpu_state
puts format('PC $%04X, A $%02X', state[:pc], state[:a])
```

```text
PC $0808, A $C1
```

`run_steps(1)` runs one processor cycle, which is 14 cycles of the main clock. To run a single one, use `run_14m_cycle`.

`reset` runs 154 cycles of the main clock before it sets the counter to zero. The processor may therefore already have executed some instructions when `cycle_count` is 0.

<a id="io-page-and-soft-switches"></a>

## Input, output and display settings

Reading or writing one of these addresses makes something happen, even if the program ignores the value. Often a whole group of addresses does the same thing.

| Address | What it does |
| --- | --- |
| `$C000–$C00F` | Returns the last key. Bit 7 is 1 if the key is new. |
| `$C010–$C01F` | Marks the key as read, which clears bit 7 |
| `$C030–$C03F` | Moves the speaker, which makes a click |
| `$C040–$C04F` | Sends a pulse on `stb` |
| `$C050`, `$C051` | Show graphics, or text |
| `$C052`, `$C053` | Fill the whole screen, or keep four rows of text at the bottom |
| `$C054`, `$C055` | Show page 1, or page 2 |
| `$C056`, `$C057` | Use low resolution, or high resolution |
| `$C058–$C05F` | Turn the four `an` outputs off (even addresses) or on (odd) |
| `$C060–$C06F` | Returns a button or paddle in bit 7 |
| `$C070–$C07F` | Starts the paddle timers, which you have to supply |
| `$C080–$C0FF` | 16 addresses for each expansion slot |

### Keyboard and speaker

The [keyboard](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/keyboard.rb) receives keys one bit at a time in the PS/2 format, so a key takes some time to arrive. A program should wait until bit 7 of `$C000` is 1. For the letter A, it reads `$C1` first, and `$41` after marking the key as read. See the [keyboard example](../showcase/apple-ii-system.md#press-a-key).

The speaker has only two positions. Sound comes from changing it quickly. To check sound without hearing it, count the changes of `speaker`.

<a id="display-memory-and-video-output"></a>

## Display

| Mode | Memory | Resolution |
| --- | --- | --- |
| Text | 1 KiB | 40 × 24 characters |
| Low resolution | The same 1 KiB | 40 × 48 blocks in 16 colors |
| High resolution | 8 KiB | 280 × 192 pixels |

The rows aren't stored in order. The formulas below give the address, with rows and columns counted from 0. All divisions are rounded down, and `base` is the first address of the page.

### Text and low resolution

A character at row `r` and column `c` is at this address:

```text
base + (r % 8) × $80 + (r / 8) × $28 + c
```

On page 1, rows 0, 1, 8 and 16 begin at `$0400`, `$0480`, `$0428` and `$0450`. Some addresses between the rows aren't shown at all.

The low six bits of a byte choose the character, and the top two choose how it looks.

| Value | Appearance |
| --- | --- |
| `$00–$3F` | Black on white |
| `$40–$7F` | Flashing |
| `$80–$FF` | Normal |

> [!NOTE]
> The `video` pin doesn't show text yet, because the [video generator](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/video_generator.rb#L85-L100) isn't connected to the character shapes. Text that you see in the browser or terminal is read from memory instead. To check text, look at the memory.

In low resolution, each byte holds two blocks, one above the other. For the block at `(x, y)`, use the text address with `c = x` and `r = y / 2`. Even rows are in bits 3 to 0, and odd rows in bits 7 to 4. The 16 colors, starting from 0, are black, magenta, dark blue, purple, dark green, gray, medium blue, light blue, brown, orange, gray, pink, light green, yellow, aqua and white.

### High resolution

Line `y` begins at this address:

```text
base + (y % 8) × $400 + ((y / 8) % 8) × $80 + (y / 64) × $28
```

On page 1, lines 0, 1, 8 and 64 begin at `$2000`, `$2400`, `$2080` and `$2028`. A pixel at column `x` is bit `x % 7` of the byte at position `x / 7`.

Each byte holds seven pixels. Bit 7 shifts all of them by half a pixel, which changes their color. A single pixel looks violet, green, blue or orange, depending on this bit and on whether its column is even or odd. Pixels next to each other look white.

<a id="terminal-renderers"></a>

### Display in the terminal

| Option | Display |
| --- | --- |
| None | Text |
| `--hires` | High resolution, drawn with braille characters |
| `--color` | High resolution in color |
| `--composite` | Adds the blur of an old television |
| `--hires-width N` | Sets the width, up to the width of the terminal |
| `--green` | Green text |

From Ruby, `read_screen` returns the text and `read_screen_array` the bytes. Both of these, and the graphics, always show page 1, even if the program has switched to page 2.

<a id="disk-ii-controller"></a>

## Disk drive

The [disk controller](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/disk_ii.rb) is in slot 6. It can only read. Programs can't write to a disk, and there is no second disk.

| Addresses | Even | Odd |
| --- | --- | --- |
| `$C0E0` to `$C0E7`, in pairs | Turn magnet 0, 1, 2 or 3 off | Turn it on. This moves the head. |
| `$C0E8`, `$C0E9` | Motor off | Motor on |
| `$C0EA`, `$C0EB` | Choose drive 1 | Choose drive 2 |
| `$C0EC`, `$C0ED` | Set Q6 to 0, and read a byte | Set Q6 to 1 |
| `$C0EE`, `$C0EF` | Set Q7 to 0 | Set Q7 to 1 |

Q7 and Q6 together choose the operation. On a real drive, `00` reads, `01` checks for write protection, `10` writes and `11` prepares a byte to write.

<a id="sector-order-and-track-data"></a>

### Disk images

The [loader](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/ruby_runner.rb#L423-L497) expects exactly 143,360 bytes: 35 tracks of 16 sectors with 256 bytes each. The sectors must be in DOS 3.3 order.

> [!WARNING]
> A ProDOS disk image has the same size but a different sector order. It loads without an error, and then doesn't start.

The loader converts each track to the form found on a real disk, with gaps and encoded bytes, which takes 6,656 bytes. After a reset, the head is on track 17. The controller moves to the next byte after each read, or when enough time has passed. Between two bytes it returns 0, so a program has to keep reading until bit 7 is 1.

This example loads three bytes on track 17 and reads them. Notice the zeros between them.

```ruby
require 'circt/examples/apple2'

disk = CIRCT::Examples::Apple2::DiskII.new('slot6')
disk.load_track(17, [0xd5, 0xaa, 0x96])
disk.set_input(:a, 0xc0ec)
disk.set_input(:device_select, 1)
disk.set_input(:io_select, 0)
disk.set_input(:pre_phase_zero, 1)
tick = lambda do |q|
  disk.set_input(:clk_2m, q)
  [0, 1].each do |level|
    disk.set_input(:clk_14m, level)
    disk.propagate
  end
end
disk.set_input(:reset, 1)
tick.call(0)
disk.set_input(:reset, 0)
samples = Array.new(6) do
  tick.call(0)
  value = [disk.get_output(:track_addr), disk.get_output(:d_out)]
  tick.call(1)
  value
end
samples.each { |position, byte| puts format('%d $%02X', position, byte) }
raise 'disk stream' unless samples == [[0, 0xd5], [0, 0], [1, 0xaa], [1, 0], [2, 0x96], [2, 0]]
```

```text
0 $D5
0 $00
1 $AA
1 $00
2 $96
2 $00
```

If a disk doesn't start, first check the image with the [disk commands](../tools/cli.md#work-with-apple-ii-disk-images).

<a id="instruction-level-bus"></a>

## The software bus

[`Apple2Bus`](https://github.com/circtio/circt-workspace/blob/main/examples/mos6502/utilities/apple2/bus.rb) imitates the Apple II's devices in ordinary Ruby, for use with the [MOS 6502](mos-6502.md). This example presses a key, marks it as read and changes the display settings.

```ruby
require 'circt/examples/mos6502'
root = ENV.fetch('CIRCT_WORKSPACE', Dir.pwd)
require File.join(root, 'examples/mos6502/utilities/apple2/bus')

bus = CIRCT::Examples::MOS6502::Apple2Bus.new('test_bus')
bus.inject_key('K'.ord)
raise 'latched key' unless bus.read(0xc000) == 0xcb
bus.read(0xc010)
raise 'strobe held' unless (bus.read(0xc000) & 0x80).zero?
bus.write(0xc050, 0)
bus.read(0xc055)
bus.read(0xc057)
bus.read(0xc030)
raise 'display' unless !bus.video[:text] && bus.video[:page2] && bus.video[:hires]
raise 'speaker' unless bus.speaker_toggles == 1
```

> [!NOTE]
> On this bus, `read` and `write` act like the processor, so reading `$C030` clicks the speaker. On the board, the runner's `read` only looks at memory and changes nothing.

[`Apple2Harness`](https://github.com/circtio/circt-workspace/blob/main/examples/mos6502/utilities/apple2/harness.rb) adds a processor, with methods to load a program, run it and read the screen. Its disk drive is also different from the one on the board: it supports two drives, and its tracks are 6,448 bytes long.

<a id="runner-modes-and-workloads"></a>

## Run the system

`bundle exec circt examples apple2 --demo` starts a demonstration. The [command-line reference](cli.md#apple-ii) lists all options.

| Mode | What runs the board |
| --- | --- |
| `--mode ruby` | Ruby. Slow, but good for looking at signals. |
| `--mode ir` | A native engine: `--sim interpret`, `jit` or `compile` |
| `--mode netlist` | The gate engines, with the same choices for `--sim` |
| `--mode verilog` | Verilator |
| `--mode circt` | Arcilator, which needs LLVM and a C compiler |

With `--debug`, press Escape to type commands. H turns high resolution on or off, C turns color on or off, and Ctrl+C ends the program.

The native engines, Verilator and Arcilator can skip part of the main clock to run faster, which `--sub-cycles` controls. For comparisons use 14, which skips nothing.

<a id="firmware-disks-and-memory-dumps"></a>

### Use your own software

| To start from | Use |
| --- | --- |
| Your own firmware | `--rom FILE` |
| A disk | `--appleiigo --disk FILE`. This also needs `disk2_boot.bin` next to the ROM file. |
| Saved memory | `--memdump FILE --pc 0800`, with the address to start at |
| A game that is already running | `--karateka --hires --color`, if you have the file |

Starting from saved memory skips the disk. If you are looking for a problem with the disk, start from the disk. Use only software that you're allowed to use.

<a id="diagnostic-coverage"></a>

### What the tests cover

The [board tests](https://github.com/circtio/circt-workspace/tree/main/spec/examples/apple2/hdl) check the processor, timing, keyboard, disk, memory and display separately.

The [Dead Test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/apple2/integration/apple2_deadtest_spec.rb) runs a diagnostic ROM on the other 6502 with the software bus. It says nothing about the board's keyboard or display. To try those, use the [Apple II in the browser](https://circt.io/simulator/?runner=apple2).
