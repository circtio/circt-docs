---
title: "Apple II bus, display and Disk II"
tags:
  - reference
  - apple2
  - ruby
---

The [Apple II board](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/apple2.rb) shares one memory port between a 6502 and a continuous video scan. A processor write to text memory, a later scan of the same address and the serial pixel stream are three different points to probe. The [system guide](../showcase/apple-ii-system.md#trace-a-text-store) shows the first two. The [implementation book](https://circt.io/blog/series/apple-ii/) follows a keyboard event through the machine and into a screen update.

The workspace also supplies a [6502 harness with a software Apple II bus](#instruction-level-bus). It is useful for testing firmware. Its clock, keyboard latch, memory policy and disk byte stream differ from the HDL board.

## Board interface

`require 'circt/examples/apple2'` exposes `CIRCT::Examples::Apple2`. The top-level `Apple2` module contains the CPU, timing, video, character ROM, keyboard, speaker toggle and slot 6 controller. The host supplies memory and external input.

| Pins | Direction and width | Connection |
| --- | --- | --- |
| `clk_14m`, `flash_clk`, `reset`, `pause` | In, 1 each | Nominal 14.31818 MHz master, slow flash clock, active-high reset and CPU pause |
| `ram_addr`, `ram_we`, `d` | Out, 16, 1 and 8 | Multiplexed address, write enable and processor write byte |
| `ram_do`, `pd` | In, 8 each | External memory read byte and fallback peripheral data |
| `video`, `color_line`, `hbl`, `vbl` | Out, 1 each | Serial pixel, color burst enable, horizontal and vertical blank |
| `ps2_clk`, `ps2_data` | In, 1 each | Idle high, serial keyboard input |
| `read_key`, `speaker` | Out, 1 each | Keyboard acknowledgement and one-bit speaker state |
| `gameport` | In, 8 | Bit selected by the low three address bits |
| `pdl_strobe`, `stb`, `an` | Out, 1, 1 and 4 | Paddle timer strobe, peripheral strobe and annunciators |
| `io_select`, `device_select` | Out, 8 each | One-hot slot ROM and device selects |
| `clk_2m`, `pre_phase_zero` | Out, 1 each | Q3 and the phase signal used for device sampling |
| `pc_debug`, `opcode_debug` | Out, 16 and 8 | Instruction address state and current opcode |
| `a_debug`, `x_debug`, `y_debug`, `s_debug`, `p_debug` | Out, 8 each | A, X, Y, stack pointer and status |

The board uses its own [CPU6502](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/cpu6502.rb). It decodes a 256-entry control table into register and flag enables, address selection, arithmetic inputs and operation. States 0–4 handle fetch, operands and indirect addressing, 5–6 handle taken branches and page changes, 7–12 handle reads, read-modify-write and stores, and 13–18 handle stack, jump and completion. Probe `debug_opc_info` on the CPU instance to see the 48-bit control word. Its `we` output is high for a write. The [standalone MOS 6502](mos-6502.md#processor-and-memory-interfaces) uses active-low write polarity on `rw` and a different controller.

### Clock phases and memory arbitration

[TimingGenerator](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/timing_generator.rb) derives the 7 MHz clock, Q3, color reference, RAS, CAS, AX, processor phases, horizontal and vertical counters and load strobes. On Q3 the CPU can advance when both `pause` and `pre_phi0` are low. External interrupt and overflow inputs are tied inactive at the board level. Pausing the CPU leaves the timing generator running.

- With `phi0 = 1` the processor selects `ram_addr`. With `phi0 = 0` the video address generator selects it.
- `ram_we` requires `cpu_we`, active-low RAS asserted and `phi0 = 1`. The external memory must also check the address range before writing.
- The video data latch captures `ram_do` while AX is high and both CAS and RAS are asserted. CPU RAM **and ROM** reads take `ram_do` directly in the [read mux](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/apple2.rb#L389-L419). A host that initializes only the internal ROM array can leave reset reads at zero.
- The [Ruby runner](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/ruby_runner.rb#L149-L226) settles the low clock phase, supplies the selected byte, propagates the rising edge and commits enabled writes below `$C000`. It samples changes on `speaker` separately.

The package includes a [RAM component](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/ram.rb) with `clk`, `cs`, `we`, `addr`, `din` and `dout`. Its default depth is 48 KiB. The Ruby board runner uses host arrays across the external pins.

## Memory map

| Byte addresses | Size | Board function |
| --- | --- | --- |
| `$0000–$00FF` | 256 B | Zero page |
| `$0100–$01FF` | 256 B | Processor stack |
| `$0200–$03FF` | 512 B | RAM |
| `$0400–$07FF` | 1 KiB | Text and low-resolution graphics page 1 |
| `$0800–$0BFF` | 1 KiB | Text and low-resolution graphics page 2, also the default load address for RAM programs |
| `$0C00–$1FFF` | 5 KiB | RAM |
| `$2000–$3FFF` | 8 KiB | High-resolution graphics page 1 |
| `$4000–$5FFF` | 8 KiB | High-resolution graphics page 2 |
| `$6000–$BFFF` | 24 KiB | RAM |
| `$C000–$C0FF` | 256 B | Keyboard, switches, strobes and slot devices |
| `$C100–$C7FF` | 7 × 256 B | Slot ROM selects, including slot 6 at `$C600` |
| `$C800–$CFFF` | 2 KiB | Peripheral data input on the current top |
| `$D000–$FFFF` | 12 KiB | Firmware including the monitor and vectors |

NMI, reset and IRQ/BRK words begin at `$FFFA`, `$FFFC` and `$FFFE`. Each word stores the low byte first. The top decodes the whole upper 12 KiB as ROM. It has no language-card bank switch or built-in expansion card for 80-column display, cassette data or a real-time clock.

## Reset and program loading

For a repeatable run, install the reset word **in the ROM image**. The Ruby runner maps index zero of the ROM array to `$D000`. Its host `write` method accepts RAM addresses only. In this mode `HeadlessRunner.setup_reset_vector` and the demo loader's writes to `$FFFC` and `$FFFD` cannot change that ROM. If the PC starts at zero, inspect those two bytes before tracing the decoder.

This example puts a program in RAM and supplies a minimal ROM. The two stores use adjacent addresses, yet land eight rows apart on screen. Run the block from the [workspace root](../installation/getting-started.md) or set `CIRCT_WORKSPACE` to that directory.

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
p board.cpu_state
```

`reset` runs 14 master ticks under reset and another 140 with reset released before clearing the runner counter. The CPU can already have executed instructions when `cycle_count` first reads zero. A Ruby `run_steps(1)` advances 14 master ticks. Use `run_14m_cycle` for a single master tick. The [book trace](https://circt.io/blog/apple-ii-bus/#machine) counts master ticks.

## I/O page and soft switches

In the [address decoder](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/apple2.rb#L278-L388) several addresses select an entire group of 16. The speaker and video switch logic tests the address and clock phase. A read can change the machine even if software ignores the returned byte.

| Address | Action |
| --- | --- |
| `$C000–$C00F` | Read seven-bit key data with a new-key strobe in bit 7 |
| `$C010–$C01F` | Assert `read_key` to clear the strobe |
| `$C030–$C03F` | Latch the [speaker toggle](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/audio_pwm.rb#L73-L99) for a Q3 edge |
| `$C040–$C04F` | Assert `stb` |
| `$C050`, `$C051` | Select graphics or text |
| `$C052`, `$C053` | Disable mixed mode or reserve the bottom four rows for text |
| `$C054`, `$C055` | Select page 1 or 2 |
| `$C056`, `$C057` | Select low or high resolution in graphics mode |
| `$C058–$C05F` | Clear or set annunciators 0–3 in even and odd pairs |
| `$C060–$C06F` | Return a selected gameport input on bit 7 |
| `$C070–$C07F` | Assert `pdl_strobe`. An external source must supply paddle timing |
| `$C080–$C0FF` | Eight groups of 16 slot device registers |

The [keyboard](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/keyboard.rb) receives PS/2 frames, tracks modifiers and break codes, and translates scan codes to a latched byte. [PS2Encoder](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/input/ps2_encoder.rb) queues transmissions in the runner. Allow time for the serial frame before polling the strobe. In the [keyboard diagnostic](../showcase/apple-ii-system.md#keyboard-strobe-and-character-echo) key A reads as `$C1` before acknowledgement and `$41` afterward. Test bit 7 to determine readiness.

Each selected speaker access changes the held one-bit level. Count edges to debug sound even if audio output is disabled. The package also contains `AudioPWM` and `AudioMixer` for other output paths. The board instantiates `SpeakerToggle`.

## Display memory and video output

The [timing circuit](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/timing_generator.rb#L132-L173) derives interleaved page addresses from horizontal and vertical counters. The formulas below use zero-based coordinates in the visible area. All divisions discard the remainder.

| Mode | Allocation | Visible data |
| --- | --- | --- |
| Text | 1 KiB at `$0400` or `$0800` | 40 × 24 character cells |
| Low resolution | Same two pages | 40 × 48 four-bit colors |
| High resolution | 8 KiB at `$2000` or `$4000` | 280 × 192 pixels with one phase bit per seven pixels |

### Text and low resolution

For text row `r` and column `c`, use `base + (r % 8) × $80 + (r / 8) × $28 + c`. Rows 0, 1, 8 and 16 of page 1 begin at `$0400`, `$0480`, `$0428` and `$0450`. The 960 visible cells leave 64 bytes distributed across gaps.

The low six bits select one of 64 glyphs. `$00–$3F` selects inverse video, `$40–$7F` flashes and `$80–$FF` is normal. The [character ROM](../showcase/apple-ii-system.md#read-a-glyph-locally) uses the six glyph bits and three scan-line bits for a 9-bit address. The [video generator](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/video_generator.rb#L85-L100) presently loads five zero bits in place of that ROM output. Inspect text in RAM and test the glyph ROM separately. A terminal or browser character validates the memory byte only.

For low-resolution pixel `(x, y)` use the text address with `c = x` and `r = y / 2`. Even lines use bits 3–0, odd lines bits 7–4. The conventional palette in index order is black, magenta, dark blue, purple, dark green, gray, medium blue, light blue, brown, orange, a second gray, pink, light green, yellow, aqua and white.

### High resolution

Scan line `y` begins at `base + (y % 8) × $400 + ((y / 8) % 8) × $80 + (y / 64) × $28`. Page 1 lines 0, 1, 8 and 64 begin at `$2000`, `$2400`, `$2080` and `$2028`. Read byte `x / 7`, bit `x % 7`. Bit 7 selects a half-pixel delay that changes the artifact colors. Horizontal parity, neighboring bits and delay determine whether isolated pixels appear violet or green, blue or orange. Adjacent lit pixels can produce white.

[VideoGenerator](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/video_generator.rb) pipelines the graphics enable, applies the mixed-mode boundary, selects low-resolution nibbles or high-resolution shift data, and blanks outside the visible region. Probe `color_line` together with `video` to distinguish monochrome text lines from graphics.

### Terminal renderers

The [text renderer](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/renderers/text_renderer.rb) converts display bytes to terminal characters. `--hires` uses [Braille cells](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/renderers/braille_renderer.rb) of two by four dots. `--color` implies high resolution and uses [ANSI artifact colors](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/renderers/color_renderer.rb) with half blocks. `--composite` adds horizontal filtering. `--hires-width N` overrides the preferred width, capped to the terminal. `--green` selects the green text treatment.

The Ruby runner's `read_screen_array` returns raw 24 × 40 bytes and `read_screen` returns one string per row. These helpers read page 1. Its high-resolution bitmap and terminal renderers also use page 1. After changing `$C055`, inspect the second page directly to check page flipping.

## Disk II controller

[DiskII](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/disk_ii.rb) decodes slot ROM accesses at `$C600–$C6FF` through `io_select`. Device accesses use `device_select`. The board feeds the controller the processor address `a` and data `d_in`. Return data leaves through `d_out`.

| Even and odd addresses | Even access | Odd access |
| --- | --- | --- |
| `$C0E0/1`, `$C0E2/3`, `$C0E4/5`, `$C0E6/7` | Disable head phase 0, 1, 2 or 3 | Enable that phase |
| `$C0E8/9` | Motor off | Motor on |
| `$C0EA/B` | Select drive 1 | Select drive 2 |
| `$C0EC/D` | Clear Q6 and sample data | Set Q6 |
| `$C0EE/F` | Clear Q7 | Set Q7 |

Q7 and Q6 conventionally encode read, sense write protection, write and load write latch for bit pairs `00` through `11`. The HDL latches the controls and reports `d1_active` or `d2_active`. It has one set of track storage and returns data on the low-C access. Host loading writes the buffer. Guest disk writes and separate writable media for two drives are outside this path.

### Sector order and track data

The [Ruby loader](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/ruby_runner.rb#L423-L497) expects exactly 143,360 bytes, arranged as 35 tracks of 16 sectors of 256 bytes. Physical sectors 0 through 15 draw from logical sectors `0, 7, 14, 6, 13, 5, 12, 4, 11, 3, 10, 2, 9, 1, 8, 15`. Verify DOS 3.3 sector order independently of the image filename and filesystem. A ProDOS-order image can have the right size with the wrong sector mapping.

The encoder emits synchronization gaps, 4-and-4 address bytes and 6-and-2 data encoding. It sizes each track to 6,656 bytes (`$1A00`). The controller indexes the result by `track × 6656 + track_addr`. It resets the head phase to 70, giving track `70 >> 2 = 17`. It samples device selection and the address from the previous master tick on the rising 2 MHz event. A qualified `$C0EC` access or an expired byte timer advances the internal counter. Its low bit selects a valid byte or zero.

This test holds the slot register selected and supplies three track bytes at the reset head position. A read of the buffer alone would miss the alternating valid and empty samples.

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
p samples
raise 'disk stream' unless samples == [[0, 0xd5], [0, 0], [1, 0xaa], [1, 0], [2, 0x96], [2, 0]]
```

The [peripheral trace](https://circt.io/blog/apple-ii-peripherals/#machine) contains the same register access with an empty drive. Use the [disk tools](../tools/cli.md#work-with-apple-ii-disk-images) to inspect a local image before debugging a boot.

## Instruction-level bus

[Apple2Bus](https://github.com/circtio/circt-workspace/blob/main/examples/mos6502/utilities/apple2/bus.rb) connects the separate MOS 6502 runners to software I/O handlers. Its `read` and `write` perform device side effects. The HDL board runner's host memory helpers simply inspect or update memory. This distinction matters when a test reads a switch as a probe.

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

[Apple2Harness](https://github.com/circtio/circt-workspace/blob/main/examples/mos6502/utilities/apple2/harness.rb) supplies a runner with `load_rom`, `load_ram`, `reset`, `run_until(max_cycles: ...)`, `cpu_state` and screen access. Its [Disk2](https://github.com/circtio/circt-workspace/blob/main/examples/mos6502/utilities/input/disk2.rb) helper accepts two drive indices, reports write protection and advances one byte per read with the motor on. That helper wraps after 6,448 byte positions. It uses a different stream model from the 6,656-byte HDL track buffer.

## Runner modes and workloads

The [CLI reference](cli.md#apple-ii) lists the system options. The [terminal entry point](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/bin/apple2) accepts `bundle exec circt examples apple2` with a binary and `--address` (hex, default `0800`), or an image option. Use `--debug` to inspect the CPU and `--audio` for speaker output. In debug mode Escape toggles command input. H toggles high resolution and C toggles color. Ctrl+C exits.

| Mode | Runner and timing |
| --- | --- |
| `--mode ruby` | [Handwritten components](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/ruby_runner.rb), fixed 14 master ticks per step |
| `--mode ir` | [Word-level runtime](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/ir_runner.rb), `--sim interpret`, `jit` or `compile` |
| `--mode netlist` | [Gate-level runtime](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/netlist_runner.rb), same simulation choices |
| `--mode verilog` | [Verilator](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/verilator_runner.rb) compiles the exported RTL |
| `--mode circt` | [Arcilator](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/arcilator_runner.rb) requires LLVM and a native compiler |

[HeadlessRunner](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/runners/headless_runner.rb) exposes `mode:`, `sim:` and `sub_cycles:` to Ruby callers using the full workspace runtime. IR and netlist default to `compile`. IR, Verilator and Arcilator accept 1–14 master ticks per step. Reducing `--sub-cycles` changes the amount of simulated time in a step. Use 14 for timing comparisons. `--speed` controls the number of steps per terminal frame. Compare elapsed master ticks and final memory at a common PC before comparing throughput.

### Firmware, disks and memory dumps

- `--rom FILE` supplies firmware. `--appleiigo` uses `examples/apple2/software/roms/appleiigo.rom`. `--appleiigo --disk FILE` also loads a disk. The disk option selects the AppleIIGo path in the terminal loader. The Ruby disk loader looks for `disk2_boot.bin` in the same ROM directory.
- `--memdump FILE --pc 0800` loads memory from address zero. The [terminal task](https://github.com/circtio/circt-workspace/blob/main/examples/apple2/utilities/tasks/run_task.rb#L165-L213) prepares a boot ROM with a jump to the requested PC, or patches a copy of the firmware reset word.
- `--karateka --hires --color` uses the local memory dump and entry `$B82A`. Restoring a snapshot skips the earlier disk accesses. Use a firmware boot from disk when investigating slot 6. Supply only images you have permission to use.

### Diagnostic coverage

The [board checks](https://github.com/circtio/circt-workspace/tree/main/spec/examples/apple2/hdl) exercise the CPU, timing, keyboard, disk, memory and display blocks. The [Dead Test integration](https://github.com/circtio/circt-workspace/blob/main/spec/examples/apple2/integration/apple2_deadtest_spec.rb) runs diagnostic ROM v1.0.1 at `$F800` on the compiled standalone MOS 6502 netlist with an Apple II bus. It checks speaker activity after 50,000 steps, text mode selection after 80,000 and a text-page write after 120,000. Passing those checks leaves the board's PS/2 and pixel pipelines untested. Use the [Apple II simulator](https://circt.io/simulator/?runner=apple2) or the board-level Ruby program above to examine those interfaces.
