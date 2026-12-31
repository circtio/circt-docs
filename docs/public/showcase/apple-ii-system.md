---
title: "Apple II system"
tags:
  - showcase
  - apple2
  - ruby
---

The Apple II has one block of memory that both the processor and the display use. They take turns: during one half of each clock cycle the processor has access, and during the other half the display does. This guide shows how that sharing works, how text gets onto the screen and what happens when you press a key.

<figure class="circuit-figure">
  <fieldset class="drawing">
    <legend>RAM address by clock phase</legend>
    <div class="bank address-bank">
      <label class="node">
        <span><input type="radio" name="ram-phase" class="cpu-address" checked>CPU</span>
        <strong>phi0 = 1</strong>
        <small>Address $0401</small>
      </label>
      <label class="node">
        <span><input type="radio" name="ram-phase" class="video-address">Video</span>
        <strong>phi0 = 0</strong>
        <small>Address $0400</small>
      </label>
    </div>
    <svg class="wires" viewBox="0 0 600 36" preserveAspectRatio="none" aria-hidden="true">
      <path class="cpu-input" d="M150 0V9Q150 16 157 16H300"/>
      <path class="video-input" d="M450 0V9Q450 16 443 16H300"/>
      <path d="M300 16V36M294 29L300 36L306 29"/>
      <circle cx="300" cy="16" r="3.5"/>
    </svg>
    <div class="node core">
      <span>Address multiplexer</span>
      <strong class="cpu-output">ram_addr = $0401</strong>
      <strong class="video-output">ram_addr = $0400</strong>
    </div>
    <svg class="wires" viewBox="0 0 600 36" preserveAspectRatio="none" aria-hidden="true">
      <path d="M300 0V36M294 29L300 36L306 29"/>
    </svg>
    <div class="node">
      <span>Shared RAM</span>
      <output class="ram-output" aria-live="polite">
        <strong class="cpu-output">ram_we = 1</strong>
        <small class="cpu-output">Store the CPU byte at $0401</small>
        <strong class="video-output">ram_we = 0</strong>
        <small class="video-output">Read the display byte at $0400</small>
      </output>
    </div>
  </fieldset>
  <figcaption>Switch the clock phase to see whose address reaches memory. The processor is trying to write in both cases (<code>cpu_we</code> is high and <code>ras_n</code> is low), but memory accepts the write only in the processor's half. The <a href="#write-to-the-text-screen">running board</a> below drives the actual pins.</figcaption>
</figure>

The clock signal that decides whose turn it is is called `phi0`. The dollar sign marks a hexadecimal address.

<a id="trace-a-text-store"></a>

## Write to the text screen

The text screen is a part of memory that starts at `$0400`. To show a character, a program stores a byte there, and the display picks it up when it next draws that line.

The program in this simulator fills the whole screen. Each step moves to the next write, so you can compare the address and byte with the character that appears.

<div data-lab="apple2"><a hidden href="https://circt.io/embed/v1/index.html?demo=apple2&view=inspect">Open this circuit on circt.io</a></div>

<a id="keyboard-input-and-text-memory-addressing"></a>

## Find a character's address

The screen has 24 rows of 40 characters, but the rows aren't stored one after another. Row 1 starts 128 bytes after row 0, and row 8 starts only 40 bytes after row 0. That is why the simulator above doesn't fill the screen from top to bottom.

This program calculates the address of every character. It then checks that no two share an address and that all of them are inside the text page. Save it as `text_cells.rb` and run `ruby text_cells.rb`. It uses plain Ruby and needs no gems.

```ruby
def cell(row, column)
  0x0400 + (row & 7) * 0x80 + (row >> 3) * 0x28 + column
end

visible = 24.times.flat_map do |row|
  40.times.map { |column| cell(row, column) }
end
raise 'alias' unless visible.uniq.size == 960
raise 'outside text page' unless visible.all? { |a| a.between?(0x0400, 0x07ff) }
raise 'row order' unless [0, 1, 8].map { |r| cell(r, 0) } == [0x400, 0x480, 0x428]
puts "#{visible.size} characters, #{1024 - visible.size} unused bytes"
```

```text
960 characters, 64 unused bytes
```

The unused bytes are small gaps at the end of each group of three rows. A mistake in this calculation has a visible effect. In [this demo](https://circt.io/embed/v1/index.html?demo=apple2&view=inspect&preset=echo&checkpoint=wrap), set **Wrap at** to 41 columns instead of 40, and the next character lands eight rows further down.

<a id="keyboard-strobe-and-character-echo"></a>

## Press a key

When you press a key, the keyboard sends a code, one bit at a time. The controller turns it into a character, saves it and sets a **strobe**, a flag that says "there is a new key".

Select **A** in this simulator and follow what the program does:

1. It keeps reading `$C000` until bit 7 is set, which means that a key has arrived.
2. It stores the byte at `$0400`. For the letter A this is `$C1`, which includes the flag in bit 7.
3. It reads `$C010`, which clears the flag.
4. It reads `$C000` again and stores the result at `$0401`. This time the byte is `$41`, the same letter without the flag.

<div data-lab="apple2" data-preset="keyboard"><a hidden href="https://circt.io/embed/v1/index.html?demo=apple2&view=inspect&preset=keyboard">Open this circuit on circt.io</a></div>

**Tests** checks both bytes for the keys A, B and 2.

<a id="trace-the-memory-map"></a>

These are the addresses used in this guide.

| Address | What it does |
| --- | --- |
| `$0400`–`$07FF` | First text page |
| `$C000` | Read the last key and its flag |
| `$C010` | Clear the flag |
| `$C030` | Click the speaker |
| `$C051` | Switch to text display |

<a id="read-a-glyph-locally"></a>

## Read the shape of a letter

A byte on the screen is only a number. The shape of each letter comes from the [character ROM](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/character_rom.rb). You give it a character and a row, and it returns the five pixels of that row. This program reads all eight rows of the letter A. Save it as `glyph.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby glyph.rb`. It needs the `circt-examples` gem.

```ruby
require 'circt/examples/apple2'

rom = CIRCT::Examples::Apple2::CharacterROM.new('characters')
rows = 8.times.map do |row|
  rom.set_input(:addr, (1 << 3) | row)
  [0, 1].each do |clk|
    rom.set_input(:clk, clk)
    rom.propagate
  end
  rom.get_output(:dout)
end
raise 'glyph mismatch' unless rows == [4, 10, 17, 17, 31, 17, 17, 0]
rows.each { |bits| puts format('%05b', bits).tr('01', '.#') }
```

```text
..#..
.#.#.
#...#
#...#
#####
#...#
#...#
.....
```

> [!NOTE]
> The simulator's screen doesn't use this ROM yet. It turns bytes from memory directly into text, and the hardware [video generator](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/video_generator.rb#L85-L100) currently sends blank pixels in text mode. Seeing the right letter in the browser therefore tells you that memory is correct, but not that the video output is.

<a id="slot-6-and-disk-media"></a>

## Explore further

- The [main hardware file](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-apple2/lib/circt/examples/apple2/hdl/apple2.rb) connects the processor, timing, video, keyboard, speaker and disk controller.
- [Open the Apple II in the full simulator](https://circt.io/simulator/?runner=apple2) to inspect and save its memory.
- To start your own program, you need a [ROM with a reset vector](../reference/apple-ii.md#load-and-start-a-program), which tells the processor where to begin.
- The disk controller is in slot 6. The browser has no disk inserted. The book explains [how the drive works](https://circt.io/books/apple-ii/a-head-over-a-turning-disk/) and builds a controller for it. To work with disk images, use the [disk commands](../tools/cli.md#work-with-apple-ii-disk-images).
- The [Apple II book](https://circt.io/books/apple-ii/) builds a computer like this one, starting with the picture.

**Reference** · [Apple II reference](../reference/apple-ii.md)
