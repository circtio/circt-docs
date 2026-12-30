---
title: "Game Boy display and sound"
tags:
  - reference
  - gameboy
  - ruby
---

This page describes the display and sound hardware of the [Game Boy model](./game-boy.md). For an example that you can try first, see [how a tile is drawn](../showcase/game-boy-implementation.md#turn-two-bytes-into-eight-pixels).

<a id="pixel-processor-and-dma"></a>

## Display

The [display controller](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/ppu/video.rb) draws 144 lines of 160 pixels. Ten more lines follow in which nothing is drawn. This gap is called VBlank, and it's when a program usually changes the picture.

To record the picture, take one pixel whenever `lcd_clkena` is 1. A frame has exactly 23,040 of them.

### Display modes

| `lcd_mode` | What happens | When | Blocked for the processor |
| ---: | --- | --- | --- |
| 2 | Looks for the sprites on this line | First 80 dots of a line | Sprite memory (OAM) |
| 3 | Draws the line | Until 160 pixels are done, which varies | Sprite and video memory |
| 0 | Waits for the end of the line | The rest of the 456 dots | Nothing |
| 1 | VBlank | Lines 144 to 153 | Nothing |

If a write to video memory has no effect, the display was probably using it. Check `vram_cpu_allow` and `oam_cpu_allow` at that moment.

<a id="lcd-registers"></a>

### Display registers

| Address | Name | Use |
| --- | --- | --- |
| `$FF40` | LCDC | [Main settings](#lcdc-bits) |
| `$FF41` | STAT | Bits 1–0 are the current mode, and bit 2 is 1 if LY equals LYC. Bits 3–6 request an interrupt in mode 0, 1 or 2, or when LY equals LYC. |
| `$FF42–$FF43` | SCY, SCX | Scroll the background |
| `$FF44` | LY | Current line |
| `$FF45` | LYC | Line to compare with LY |
| `$FF46` | DMA | Copies 160 bytes to sprite memory |
| `$FF47–$FF49` | BGP, OBP0, OBP1 | Shades for the background and for two sprite palettes, two bits each |
| `$FF4A–$FF4B` | WY, WX | Position of the window. WX is the position plus 7. |

<a id="lcdc-bits"></a>

| LCDC bit | When it's 1 |
| ---: | --- |
| 7 | The display is on |
| 6 | The window uses the map at `$9C00` and not `$9800` |
| 5 | The window is shown |
| 4 | Tiles are numbered 0 to 255 from `$8000`. Otherwise, −128 to 127 around `$9000`. |
| 3 | The background uses the map at `$9C00` and not `$9800` |
| 2 | Sprites are 16 pixels high and not 8 |
| 1 | Sprites are shown |
| 0 | Background and window are shown |

### Tiles and sprites

A **tile** has 8 × 8 pixels and takes 16 bytes, two for each row. The pixel at column `x` is made of bit `7 − x` from both bytes, with the first byte as the lower bit. This gives a number from 0 to 3, and the palette turns it into a shade.

A [**sprite**](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/ppu/sprites.rb) takes four bytes in sprite memory:

| Byte | Contents |
| ---: | --- |
| 0 | Vertical position plus 16 |
| 1 | Horizontal position plus 8 |
| 2 | Tile number |
| 3 | Mirroring, palette and whether it's behind the background |

A line can show at most ten sprites, and ones outside the left or right edge count too. Pixels with the number 0 are transparent.

<a id="line-boundaries-and-interrupts"></a>

### Exact timing

These details matter if you compare traces or look for the start of a frame.

- The VBlank interrupt comes at dot 0 of line 144, and `lcd_vsync` stays 1 for the first 80 dots of that line.
- LY changes three dots *before* the line does. During most of the last line it's already 0. Use `lcd_vsync` to find a new frame, and not LY.
- STAT has only one interrupt signal for all its conditions. If one condition is already true, another doesn't cause a new interrupt.
- Copying to sprite memory begins at the address `value × 256` and takes 640 clock cycles. The processor can't use sprite memory during that time.
- The first line after turning the display on has different timing.

<a id="audio-channels-and-mixer"></a>

## Sound

The [sound hardware](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/sound.rb) has four channels. Write 1 to bit 7 of NR52 before anything else. Turning the sound off clears the other registers.

| Addresses | Names | Use |
| --- | --- | --- |
| `$FF10–$FF14` | NR10–NR14 | [Square wave](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/channel_square.rb) 1, with changing pitch |
| `$FF16–$FF19` | NR21–NR24 | Square wave 2 |
| `$FF1A–$FF1E` | NR30–NR34 | [Your own waveform](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/channel_wave.rb) |
| `$FF20–$FF23` | NR41–NR44 | [Noise](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/channel_noise.rb) |
| `$FF24` | NR50 | Volume: bits 6–4 for the left side, 2–0 for the right |
| `$FF25` | NR51 | Bits 7–4 send channels 4 to 1 to the left, bits 3–0 to the right |
| `$FF26` | NR52 | Bit 7 turns the sound on. Bits 3–0 show which channels are playing. |
| `$FF30–$FF3F` | – | The waveform, 32 values with four bits each |

The registers of the square channels follow the same pattern: change of pitch (channel 1 only), waveform and length, volume, low part of the pitch, and high part of the pitch with the start bit.

The volume in NR50 is multiplied by its value *plus one*, so 0 isn't silent. To mute a channel, turn off its bits in NR51.

[Length, volume and pitch](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/apu/channel_timing.rb) change in steps of 16,384 sound clock cycles: length on every second step, pitch on steps 2 and 6, and volume on step 7.

This example plays channel 1 on the left side only, with a volume of 2. The left output reaches 224 × 3 = 672, and the right one stays 0. If you control the sound hardware directly like this, set `s1_write` back to 0 between two writes.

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
puts format('status $%02X, left %d, right %d', *state)
```

```text
status $F1, left 672, right 0
```

The [board test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/apu/board_spec.rb) does the same with a program on the processor.
