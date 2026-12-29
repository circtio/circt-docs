---
title: "Game Boy processor, cartridge and display timing"
tags:
  - reference
  - gameboy
  - ruby
---

The handwritten [Gameboy wrapper](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gameboy.rb) turns a system clock, controller inputs and two external ROM interfaces into a running handheld. Its [GB core](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gb.rb) connects the SM83 CPU, work and video memory, interrupt controller, timer, serial link, pixel processor and sound channels. The host implements the cartridge bus. This split matters when a program boots successfully but fails on the first bank switch.

The [system guide](../showcase/game-boy-implementation.md) contains interactive fetch, display, wake and timer checks. The [Game Boy book](https://circt.io/blog/series/game-boy/) follows the same palette program from boot to the VBlank handler. All Ruby examples here load individual blocks from `circt-gameboy` in the [workspace](../installation/getting-started.md).

## Board pins and clock units

| Wrapper pins | Direction and width | Function |
| --- | --- | --- |
| `clk_sys`, `reset`, `speedup` | In, 1 each | System clock, active-high reset and full-rate enable |
| `is_gbc`, `is_sgb` | In, 1 each | Color and Super Game Boy mode inputs |
| `joystick` | In, 8 | Active-low switches. `$FF` releases every button |
| `boot_rom_addr`, `boot_rom_do` | Out and in, 8 each | Address and read byte for the 256-byte boot image |
| `ext_bus_a15`, `ext_bus_addr` | Out, 1 and 15 | Concatenate to form the external byte address |
| `cart_rd`, `cart_wr`, `cart_di` | Out, 1, 1 and 8 | Active-high cartridge transfer strobes and data to the cartridge |
| `cart_do` | In, 8 | Byte returned by the cartridge |
| `lcd_ce`, `lcd_clkena` | Out, 1 each | Display clock enable and valid pixel strobe |
| `lcd_data_gb`, `lcd_data` | Out, 2 and 15 | DMG shade and color value |
| `lcd_mode`, `lcd_on`, `lcd_vsync` | Out, 2, 1 and 1 | Scan phase, LCD enabled and frame sync |
| `audio_l`, `audio_r` | Out, 16 each | Left and right mixer results |

[SpeedControl](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/speedcontrol.rb) divides the clock into enables. With `speedup = 0` and pause inactive, `ce` pulses on phase 0 of eight and `ce_n` on phase 4. `ce_2x` pulses on both. With `speedup = 1`, `ce` and `ce_2x` are high every system tick. The handwritten IR and Verilator runners use this last setting for DMG stepping.

| Unit | Normal DMG relationship |
| --- | --- |
| Dot | One display tick at 4,194,304 Hz |
| T-state | One enabled CPU clock, normally one dot |
| Machine cycle | Four enabled T-states |
| Scan line | 456 dots |
| Frame | 154 lines, 70,224 dots, about 59.73 Hz |

The imported MiSTer wrapper uses eight system clocks per dot, 561,792 per ordinary enabled frame. Record the wrapper, clock unit, reset policy and LCD enable point with a trace. CGB double speed changes CPU timing relative to display timing. STOP can suspend CPU clocks while the display continues.

## Memory and devices

The [CPU read mux](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gb.rb#L477-L572) prioritizes interrupt acknowledgement and device reads. Unselected reads return `$FF`. A valid external address alone does not identify the byte the CPU accepted.

| Byte addresses | Device |
| --- | --- |
| `$0000–$00FF` | Boot ROM while enabled, then cartridge ROM. A CPU write to `$FF50` unmaps the boot ROM until reset |
| `$0100–$3FFF` | Lower cartridge ROM window, including the entry and header |
| `$4000–$7FFF` | Upper cartridge ROM window, switched on banked cartridges |
| `$8000–$97FF` | Video RAM tile data |
| `$9800–$9BFF`, `$9C00–$9FFF` | Two 32 × 32 tile maps |
| `$A000–$BFFF` | Cartridge RAM or mapper device |
| `$C000–$CFFF`, `$D000–$DFFF` | Work RAM, bank 0 and the selected bank, normally 1 |
| `$E000–$FDFF` | Echo of `$C000–$DDFF` through the same work RAM address calculation |
| `$FE00–$FE9F` | Object attribute memory (OAM), 40 records of four bytes |
| `$FEA0–$FEFF` | Unmapped |
| `$FF00` | Joypad selection and inputs |
| `$FF01–$FF02` | Serial data and control |
| `$FF04–$FF07` | Divider and timer |
| `$FF0F` | Interrupt flags, IF |
| `$FF10–$FF26`, `$FF30–$FF3F` | Sound control and wave RAM |
| `$FF40–$FF4B` | Display registers and OAM DMA |
| `$FF4D`, `$FF4F`, `$FF68–$FF6C`, `$FF76–$FF77` | Color speed, VRAM bank, palettes, priority and audio monitor registers, subject to mode |
| `$FF80–$FFFE` | 127 bytes of high RAM |
| `$FFFF` | Interrupt enable, IE |

The core instantiates two 8 KiB video banks, 32 KiB of work RAM and a 128-byte high RAM block. [Dual-port RAM](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/memory/dpram.rb) supplies separate access paths. The CPU can address 127 bytes of the high block because IE occupies the final address. DMA can select the cartridge bus or video address ahead of the CPU.

At reset the boot overlay wins on low-page reads. Place the last boot instruction so the next fetch after unmapping reaches the cartridge entry. The [cartridge trace](https://circt.io/blog/game-boy-cartridge/#machine) shows `cart_rd` and `ext_bus_addr = $0100` at dot 486. Check `cart_do` there, then `debug_ir` at the instruction latch.

## SM83 instruction execution

[SM83](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/cpu/sm83.rb) implements register updates, operation decode, arithmetic, bus strobes and instruction sequencing in one sequential component. The package also has separate [register](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/cpu/registers.rb), [ALU](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/cpu/alu.rb) and [microcode](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/cpu/mcode.rb) components for isolated tests. Follow `SM83` itself for the board's cycle timing.

- AF pairs the accumulator with flags. Bits 7, 6, 5 and 4 of F are zero, subtract, half carry and carry. The low nibble is zero. Half carry records a carry or borrow across bit 3 for ordinary byte arithmetic.
- BC, DE and HL can hold 16-bit values or separate byte registers. `(HL)` denotes the byte in memory pointed to by HL. SP indexes a downward-growing stack. PC and SP wrap at 16 bits. Multi-byte immediate words are little-endian.
- Probe `debug_pc`, `debug_ir`, `debug_sp`, `debug_acc`, `debug_f` and `debug_b` through `debug_l` for register state. `debug_clken`, `debug_m_cycle`, `debug_t_state` and `debug_halt_n` identify the active transfer. `debug_bus_a`, `debug_bus_b`, `debug_alu_op`, `debug_alu_result`, `debug_alu_flags` and `debug_save_alu` separate a computed value from a register update.

### Opcode groups

There are 244 instructions encoded without a prefix, one `$CB` prefix and 11 undefined base bytes. The latter are `D3 DB DD E3 E4 EB EC ED F4 FC FD`. The CPU enters a locked state on an illegal opcode. Inspect the last fetch and reset to recover.

| Base byte | Operations and operand selection |
| --- | --- |
| `00–3F` | Register-pair loads and arithmetic, immediate loads, indirect loads through BC, DE or HL, byte INC/DEC, accumulator rotates, DAA, CPL, SCF, CCF, NOP, STOP and relative jumps |
| `40–7F` | LD destination, source. Bits 5–3 choose destination and bits 2–0 source, ordered B, C, D, E, H, L, (HL), A. `76` is HALT |
| `80–BF` | ADD, ADC, SUB, SBC, AND, XOR, OR or CP, selected by bits 5–3. Bits 2–0 use the same source order |
| `C0–FF` | Conditional and absolute transfers, CALL, RET, RETI, RST, PUSH/POP, immediate ALU, LDH, absolute loads, SP operations, DI, EI and CB prefix |

After `CB` the high two bits select rotate/shift, BIT, RES or SET. Bits 5–3 select RLC, RRC, RL, RR, SLA, SRA, SWAP or SRL for the first group, and a bit index for the others. Bits 2–0 select the operand. Register forms take two machine cycles including the prefix. BIT on `(HL)` takes three, and a modifying operation on `(HL)` takes four.

### Read and write timing

The [bus tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/cpu/sm83_bus_spec.rb) count each machine cycle at T2. Read data must stay valid through the T3 operand sample. Write strobes cover T2 and T3, so a host that treats every active clock as a transaction can commit a write twice. Conditional JR takes two cycles when skipped and three when taken. Conditional CALL takes three or six, conditional RET two or five.

This direct CPU check loads `$0F`, adds one and writes `$10` to `$C000`. The addition crosses the low nibble, setting H alone. The three instructions take 2 + 2 + 4 machine cycles.

```ruby
require 'circt/examples/gameboy'

cpu = CIRCT::Examples::GameBoy::SM83.new('sm83')
%i[clken wait_n int_n nmi_n busrq_n].each { |port| cpu.set_input(port, 1) }
tick = lambda do |byte|
  cpu.set_input(:data_in, byte)
  [0, 1].each do |level|
    cpu.set_input(:clk, level)
    cpu.propagate
  end
end
cpu.set_input(:reset_n, 0)
tick.call(0)
cpu.set_input(:reset_n, 1)
program = [0x3e, 0x0f, 0xc6, 0x01, 0xea, 0x00, 0xc0]
writes = []
32.times do
  addr = cpu.get_output(:addr_bus)
  if cpu.get_output(:debug_t_state) == 2 && cpu.get_output(:wr_n).zero?
    writes << [addr, cpu.get_output(:data_out)]
  end
  tick.call(cpu.get_output(:rd_n).zero? ? program.fetch(addr, 0) : 0xff)
end
raise 'bus' unless writes == [[0xc000, 0x10]]
raise 'half carry' unless cpu.get_output(:debug_f) == 0x20
raise 'PC' unless cpu.get_output(:debug_pc) == 7
p writes
```

## Interrupts and sleep

The [interrupt controller](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gb.rb#L633-L692) latches requests in IF. Its upper three bits read high. IE masks pending requests. The lowest-numbered pending enabled bit wins. On acknowledge the CPU receives the vector through its data input. When acknowledge falls, the controller clears the selected request.

| Bit | Source | Vector |
| ---: | --- | --- |
| 0 | Start of vertical blank | `$0040` |
| 1 | LCD status (STAT) | `$0048` |
| 2 | Timer reload | `$0050` |
| 3 | Serial transfer complete | `$0058` |
| 4 | Falling edge on a selected joypad input | `$0060` |

With the CPU interrupt master enable set, entry takes five machine cycles, saves the return address on the stack and dispatches to the vector. EI takes effect after the following instruction, DI immediately. RETI restores the address and re-enables interrupts.

HALT with a pending enabled request and master enable clear can suppress the next fetch increment. A later request can wake an already halted CPU without a vector. STOP reaches its decision at M2/T4. With a prepared color-speed switch the core toggles speed. Otherwise it gates the CPU clock until it samples a selected active button. See the [STOP diagnostic](../showcase/game-boy-implementation.md#joypad-wake-up-after-stop).

## Joypad selection

Bits 4 and 5 written to `$FF00` select directions and actions respectively, both active low. Set a bit high to mask that row. If both rows are selected, the low nibble is their bitwise AND. Bits 7 and 6 read high. The [wrapper logic](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gameboy.rb#L236-L262) combines the controller lines before the core samples falling edges.

| Button | Runner index | Row | Read bit | Browser | Terminal |
| --- | ---: | --- | ---: | --- | --- |
| Right | 0 | Direction | 0 | → | → |
| Left | 1 | Direction | 1 | ← | ← |
| Up | 2 | Direction | 2 | ↑ | ↑ |
| Down | 3 | Direction | 3 | ↓ | ↓ |
| A | 4 | Action | 0 | Z or A | A or Z |
| B | 5 | Action | 1 | X or S | S or X |
| Select | 6 | Action | 2 | Shift or Backspace | Backspace |
| Start | 7 | Action | 3 | Enter or numpad Enter | Enter |

With direction selected, Right makes `$FF00` read `$EE`. A alone leaves `$EF`. Compare both inputs in the [joypad trace](https://circt.io/blog/game-boy-joypad/#machine). In the browser, focus the LCD in **I/O**. Leaving the tab releases inputs. The terminal extends a press for 0.1 seconds of wall time. For deterministic tests, call `board.runner.inject_key(index)`, advance `board.run_steps(clocks)`, then call `board.runner.release_key(index)`.

## Timer and serial link

[Timer](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/timer.rb) uses the enabled CPU clock. DIV at `$FF04` advances every 256 enabled counts. A DIV write clears the visible byte and sets the internal divider to 2. Its internal reset value is 8. TIMA at `$FF05` increments on a falling edge of the selected divider bit gated by TAC bit 2. TMA at `$FF06` supplies the reload value. TAC at `$FF07` reads with bits 7–3 high.

| TAC bits 1–0 | Divider bit | Enabled clocks per increment | DMG frequency |
| --- | ---: | ---: | ---: |
| `00` | 9 | 1,024 | 4,096 Hz |
| `01` | 3 | 16 | 262,144 Hz |
| `10` | 5 | 64 | 65,536 Hz |
| `11` | 7 | 256 | 16,384 Hz |

TIMA wraps to zero before the reload. Four enabled clocks later the reload and IRQ coincide. A TIMA write can cancel the early pending overflow. A TMA write during the final overflow stage updates TIMA as well. This check locates the wrap by value so the initial divider phase stays separate from the measured delay.

```ruby
require 'circt/examples/gameboy'

timer = CIRCT::Examples::GameBoy::Timer.new('timer')
timer.set_input(:ce, 1)
timer.set_input(:cpu_sel, 1)
tick = lambda do |addr, data = nil|
  timer.set_input(:cpu_addr, addr)
  timer.set_input(:cpu_wr, data.nil? ? 0 : 1)
  timer.set_input(:cpu_di, data || 0)
  [0, 1].each do |level|
    timer.set_input(:clk_sys, level)
    timer.propagate
  end
  [timer.get_output(:cpu_do), timer.get_output(:irq)]
end
timer.set_input(:reset, 1)
tick.call(0)
timer.set_input(:reset, 0)
tick.call(2, 0x42)
tick.call(1, 0xff)
tick.call(3, 0x05)
samples = Array.new(24) { tick.call(1) }
wrap = samples.index([0, 0])
raise 'reload timing' unless wrap && samples.index([0x42, 1]) == wrap + 4
raise 'IRQ width' unless samples[wrap + 5] == [0x42, 0]
p samples[wrap, 6]
```

[Link](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/link.rb) shifts the byte in SB at `$FF01`. SC at `$FF02` uses bit 7 to start and bit 0 to select an internal clock. The internal path shifts one bit every 512 enabled CPU clocks. The external path detects falling edges. On bit eight, the transfer ends and requests interrupt 3. The wrapper holds external clock low and incoming data high. Probe SB, SC and IF in the [serial and timer trace](https://circt.io/blog/game-boy-peripherals/#machine) to distinguish a completed transfer from a timer overflow.

## Pixel processor and DMA

The [Video controller](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/ppu/video.rb) starts with LCDC cleared in the board. When enabled it scans 144 visible lines and ten VBlank lines. Capture one shade or color **only on `lcd_clkena`**. A frame contains 23,040 valid pixels. Sampling every `lcd_ce` includes blanking and fetch stalls.

| `lcd_mode` | Phase | Duration and access |
| ---: | --- | --- |
| 2 | Object search | Normally 80 dots at the start of each visible line. CPU OAM accesses are blocked |
| 3 | Drawing | Fetch and combine background, window and sprite pixels until 160 are emitted. CPU OAM and VRAM access is blocked |
| 0 | Horizontal blank | Remaining dots of the 456-dot line. CPU access resumes subject to DMA and boundary gates |
| 1 | Vertical blank | Physical lines 144–153, with a final one-dot DMG transition |

Mode 3 varies with fine scroll, window activation and object fetches. The first line after enabling the display has separate initialization timing. The [access gates](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/ppu/video.rb#L373-L409) also account for the dot before bus takeover and the last drawing dot. Use `oam_cpu_allow` and `vram_cpu_allow` to diagnose a rejected write.

### LCD registers

| Address | Register | Behavior |
| --- | --- | --- |
| `$FF40` | LCDC | Bit 7 enables display, 6 chooses the window map, 5 enables window, 4 selects tile data addressing, 3 chooses the background map, 2 selects 8 × 16 objects, 1 enables objects and 0 enables the DMG background and window |
| `$FF41` | STAT | Bits 1–0 report mode and bit 2 coincidence. Bits 3–6 enable mode 0, mode 1, mode 2 and coincidence interrupts |
| `$FF42–$FF43` | SCY, SCX | Background scroll in pixels |
| `$FF44–$FF45` | LY, LYC | Readable line and comparison value |
| `$FF46` | DMA | Start a 160-byte OAM copy from the written page number |
| `$FF47–$FF49` | BGP, OBP0, OBP1 | Four two-bit shade fields per palette, indexed by pixel value |
| `$FF4A–$FF4B` | WY, WX | Window Y and horizontal origin plus seven |

Each background or window map starts at `$9800` or `$9C00`. A tile is 8 × 8 pixels in 16 bytes. LCDC bit 4 set uses unsigned tile numbers starting at `$8000`. Clear uses signed offsets from `$9000`. The pixel at column `x` in a tile row takes bit `7 − x` from each of two bytes, low plane first. The resulting index selects a palette pair. [Inspect all eight pixels](../showcase/game-boy-implementation.md#decode-eight-pixels-from-two-tile-bytes) before checking the final shade.

[Sprites](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/ppu/sprites.rb) scans OAM in order and retains up to ten entries intersecting a line, including entries hidden horizontally. Each record contains Y plus 16, X plus 8, tile number and attributes. The object pipeline applies flipping, priority and palette selection. Object color index zero is transparent. A lower-priority object can appear over background index zero. See the [pixel pipeline checks](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/ppu/video_pipeline_spec.rb) for clipping and overlap cases.

### Line boundaries and interrupts

`lcd_vsync` is asserted for the first 80 dots of physical line 144. The VBlank interrupt begins at line 144, dot 0. The [LY circuit](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/ppu/video.rb#L411-L437) advances the visible line register at dot 453, three dots before the physical boundary. On the final DMG line it reports zero from dot 3 onward while the display remains in VBlank. STAT combines the enabled sources and requests an interrupt on their combined rising edge. Logging LY alone can misidentify the frame boundary.

Writing page `p` to DMA starts reads at `p × 256`. The destination runs from `$FE00` through `$FE9F`, one write per four enabled CPU clocks. During these 640 clocks the OAM port belongs to DMA. The [GB memory mux](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gb.rb#L582-L627) selects cartridge, VRAM or work RAM data according to the source.

## Audio channels and mixer

[Sound](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/sound.rb) receives `ce_2x`. Its local `s1_addr` is a register offset from `$FF10`. The write pulse detector accepts one change per asserted write, so lower `s1_write` between independent writes. Enable NR52 bit 7 before programming channel control. Powering down clears the channel registers.

| Addresses | Registers | Signal path |
| --- | --- | --- |
| `$FF10–$FF14` | NR10–NR14 | [Square 1](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/channel_square.rb) sweep, duty/length, volume envelope, low frequency, high frequency and trigger |
| `$FF16–$FF19` | NR21–NR24 | Square 2 uses the same duty, length, envelope, pitch and trigger logic with sweep disabled |
| `$FF1A–$FF1E` | NR30–NR34 | [Wave channel](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/channel_wave.rb) DAC enable, length, output level, low frequency, high frequency and trigger |
| `$FF20–$FF23` | NR41–NR44 | [Noise channel](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/channel_noise.rb) length, envelope, shift register clock/width and trigger |
| `$FF24` | NR50 | Gain, bits 6–4 for left and 2–0 for right |
| `$FF25` | NR51 | Bits 7–4 route channels 4–1 to the left, bits 3–0 route them to the right |
| `$FF26` | NR52 | Power in bit 7, channel-active indicators in bits 3–0 |
| `$FF30–$FF3F` | Wave RAM | Sixteen bytes, 32 four-bit samples, upper nibble first |

The [timing logic](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/channel_timing.rb) handles length and envelope changes. One sequencer step takes 16,384 enabled APU clocks. Length counts on even steps, sweep on steps 2 and 6, envelope on step 7. Each [DAC](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/dac.rb) contributes a signed value. Routing selects the sum for each side. The mixer multiplies that sum by the three-bit gain **plus one**. Clear the route to mute a channel.

This isolated test routes channel 1 left with a gain field of two. The right output stays zero. The left reaches 224 × 3 after the trigger delay. The [board test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/apu/board_spec.rb) checks the same path through CPU register writes.

```ruby
require 'circt/examples/gameboy'

apu = CIRCT::Examples::GameBoy::Sound.new('apu')
apu.set_input(:ce, 1)
apu.set_input(:is_gbc, 0)
apu.set_input(:remove_pops, 0)
tick = lambda do
  [0, 1].each do |level|
    apu.set_input(:clk, level)
    apu.propagate
  end
end
apu.set_input(:reset, 1)
tick.call
apu.set_input(:reset, 0)
[[0x26, 0x80], [0x25, 0x10], [0x24, 0x20], [0x12, 0xf2], [0x14, 0x80]].each do |reg, byte|
  apu.set_input(:s1_addr, reg - 0x10)
  apu.set_input(:s1_writedata, byte)
  apu.set_input(:s1_write, 1)
  tick.call
  apu.set_input(:s1_write, 0)
  tick.call
end
apu.set_input(:s1_addr, 0x16)
apu.set_input(:s1_read, 1)
24.times { tick.call }
state = %i[s1_readdata snd_left snd_right].map { |port| apu.get_output(port) }
raise 'power or routing' unless state == [0xf1, 672, 0]
p state
```

## Cartridge banking

Header bytes `$0147`, `$0148` and `$0149` identify cartridge type, ROM capacity and RAM capacity. A 32 KiB cartridge fits both ROM windows without switching. Larger cartridges use writes in the ROM address range to change the mapping. The package defines [header constants](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/mappers/mappers.rb) and standalone controllers. The runner must also implement the cartridge protocol. The [compiled runtime bus](https://github.com/circtio/circt-runtime/blob/main/ir/common/gameboy_bus.rs#L41-L72) special-cases MBC1 types `$01–$03` for ROM switching. Check runner support independently for save RAM, clocks and other controllers.

### MBC1

The [MBC1 component](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/mappers/mbc1.rb) accepts a seven-bit ROM mask and two-bit RAM mask. Writing a low nibble of `$A` to `$0000–$1FFF` enables RAM. `$2000–$3FFF` sets five low ROM bank bits, mapping zero to one. `$4000–$5FFF` sets two upper bits and `$6000–$7FFF` selects the mode.

| Mode | Lower ROM | Upper ROM | RAM bank |
| --- | --- | --- | --- |
| 0 | 0 | Upper bits × 32 + effective low bits | 0 |
| 1 | Upper bits × 32 | Upper bits × 32 + effective low bits | Upper bits |

The following sequence writes zero to the low selector and two to the upper selector. In mode 1 the lower and upper windows select consecutive banks 64 and 65.

```ruby
require 'circt/examples/gameboy'

mbc = CIRCT::Examples::GameBoy::MBC1.new('bank')
mbc.set_input(:ce, 1)
mbc.set_input(:rom_mask, 0x7f)
mbc.set_input(:ram_mask, 3)
write = lambda do |addr, value|
  mbc.set_input(:cpu_wr, 1)
  mbc.set_input(:cpu_addr, addr)
  mbc.set_input(:cpu_di, value)
  [0, 1].each do |level|
    mbc.set_input(:clk, level)
    mbc.propagate
  end
end
mbc.set_input(:reset, 1)
write.call(0, 0)
mbc.set_input(:reset, 0)
write.call(0x0000, 0x0a)
write.call(0x2000, 0)
write.call(0x4000, 2)
write.call(0x6000, 1)
banks = %i[rom_bank_0 rom_bank ram_bank ram_enable].map { |port| mbc.get_output(port) }
raise 'bank selection' unless banks == [64, 65, 2, 1]
p banks
```

### MBC2, MBC3 and MBC5

| Controller | Addressing and side effects |
| --- | --- |
| [MBC2](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/mappers/mbc2.rb), types `05–06` | Below `$4000`, A8 low selects RAM enable and A8 high selects four ROM bits, with bank zero mapped to one. The 9-bit RAM address indexes 512 four-bit cells |
| [MBC3](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/mappers/mbc3.rb), types `0F–13` | RAM/clock enable below `$2000`, seven ROM bits at `$2000–$3FFF`, RAM bank 0–3 or RTC register `08–0C` at `$4000–$5FFF`. The extended MBC30 mode widens the selectors |
| [MBC5](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/mappers/mbc5.rb), types `19–1E` | Low eight ROM bits at `$2000–$2FFF`, ninth bit at `$3000–$3FFF`. Bank zero is valid. Four RAM bits at `$4000–$5FFF` address up to 16 banks, with bit 3 exposed as rumble |

MBC3 uses `ce_32k` for clock ticks. The host writes Unix seconds to `rtc_time` bits 31–0 and toggles bit 32 for a new timestamp. Write 0 then 1 at `$6000–$7FFF` to snapshot seconds, minutes, hours and the nine-bit day count with halt and overflow. The [RTC tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/mappers/mbc3_spec.rb) cover latching, rollover, halt and restoring elapsed time.

## Runner and LCD capture

The [browser runner](https://circt.io/simulator/?runner=gameboy) opens the handwritten system in **I/O**. The [runner configuration](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/config.json) selects Verilator, a DMG boot image and a cartridge. Title, menu and Level 1 checkpoints belong to specific engines and images. A cold boot starts firmware at reset. The [web simulator reference](web-simulator.md#game-boy-runner) covers state loading, input and trace controls.

From the workspace, `bundle exec circt examples gameboy --demo --headless --cycles 1000` runs a bounded startup check. The default path requires the native compiler. At this point the LCD can still be blank. Use `--pop` for the supplied application workload or supply a local `.gb` path as the last argument. The CPU diagnostic image lives at `examples/gameboy/software/roms/cpu_instrs.gb`. The ordinary CLI uses `dmg_boot.bin` from the same directory.

| Selection | Execution path |
| --- | --- |
| `--mode ir --sim compile` | [Native IR runner](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/runners/ir_runner.rb), the CLI default. Also supports `interpret` and `jit` |
| `--mode verilog --use-rhdl-source` | [Verilator](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/runners/verilator_runner.rb) on RTL exported from the handwritten Ruby hierarchy |
| `--mode verilog` or `--mode circt` with an import tree | [Staged source selection](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/cli.rb) for Verilator or [Arcilator](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/runners/arcilator_runner.rb). Specify `--source DIR`. The CLI accepts one source selector at a time |
| `--mode ruby` | [Simplified terminal model](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/runners/ruby_runner.rb) initializes post-boot registers and advances counters without fetching instructions. Use the direct hardware components above for Ruby pin tests |

For programmatic access, [HeadlessRunner](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/runners/headless_runner.rb) defaults to the simplified model. Specify `mode: :ir, sim: :compile` to match the CLI. Load the cartridge, reset, advance by a bounded number of steps and compare `cpu_state`, `cycle_count`, `frame_count` and `read_framebuffer`. Close the underlying native runner after use.

The [LCD renderer](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/renderers/lcd_renderer.rb) accepts a 144-row framebuffer for `render_ascii`, `render_braille` or `render_color`. `--lcd-width` controls terminal width and `--speed` the clocks per update. `--audio` requests the optional terminal audio path. To compare engines, capture raw row-major shade bytes at the same VBlank. Terminal scaling and wall-clock display rate can hide differences.

### Integration coverage

The [stripe fixture](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/lcd_fixture.rb) supplies firmware that enables the display, leaves the boot overlay and loops on a cartridge instruction. The [scanout test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/ppu/scanout_spec.rb) compares all 160 × 144 pixels. The [gameplay check](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/import/gameplay_spec.rb) goes further, applying ten button holds and checking 17 screens through Level 1 of Prince of Persia. Its title checkpoint is 28,049,320 dots after reset and the last screen is at 101,082,272 dots. These are fixed observations on one DMG cartridge. Compare the first mismatched PC, bank, joypad row and scan line before looking at a final screenshot.

## Color and Super Game Boy limits

The board has `is_gbc` and `is_sgb` inputs. KEY1 at `$FF4D` exposes the current speed in bit 7 and a prepare bit in bit 0. VBK at `$FF4F` selects the video bank. Color palette registers at `$FF68–$FF6B` provide index and data pairs for background and objects. The pixel pipeline supports 15-bit color, attributes, object priority and eight palettes per group. PCM monitor registers at `$FF76–$FF77` expose pairs of four-bit channel values in color mode.

The separate [HDMA block](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/dma/hdma.rb) describes source, destination and transfer control at `$FF51–$FF55`. The current GB top connects HDMA outputs but leaves the complete register and copy path unwired. Work RAM has bank-address logic with zero mapped to bank one, but the board decoder lacks an SVBK write at `$FF70`. The DMG tests establish neither full CGB compatibility nor Super Game Boy borders, multiplayer or console audio. For the hardware register specification, see [Pan Docs](https://gbdev.io/pandocs/).
