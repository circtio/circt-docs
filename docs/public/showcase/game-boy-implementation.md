---
title: "Game Boy system"
tags:
  - showcase
  - gameboy
  - ruby
---

This Game Boy is written in Ruby, with a processor, screen, sound, timers and buttons. Small test programs replace the cartridge, so you can study one part at a time. This guide follows the processor as it reads its first instructions, shows how two bytes become eight pixels, and wakes the machine with a button.

Time in these simulators is measured in **dots**. One dot is the time the screen needs for one pixel, and a single instruction takes several. The dollar sign marks a hexadecimal number.

<a id="sm83-instruction-fetch"></a>

## Watch the first instructions

The processor is called the SM83. This program begins by loading three registers: `HL` with `$8000`, `B` with 16 and `A` with `$55`. Match each instruction the processor reads with the register that changes.

<div data-lab="gameboy" data-preset="fetch"><a hidden href="https://circt.io/embed/v1/index.html?demo=gameboy&view=inspect&preset=fetch">Open this circuit on circt.io</a></div>

The [processor](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/cpu/sm83.rb) and the [complete system](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gameboy.rb) are both single Ruby files. You can open the demo at the moment when the processor [starts reading the cartridge](https://circt.io/embed/v1/index.html?demo=gameboy&view=inspect&preset=palette&checkpoint=handoff).

<a id="tile-bitplanes-and-palette-mapping"></a><a id="decode-eight-pixels-from-two-tile-bytes"></a>

## Turn two bytes into eight pixels

The screen is made of tiles, and each row of a tile is stored in two bytes. To find a pixel's color, take one bit from each byte. Together they make a number from 0 to 3. A **palette** then says which shade of gray to use for each of the four numbers.

This program writes `$55` into every byte of a tile. In binary, `$55` is `01010101`. Because both bytes are the same, each pixel is either 0 or 3, and you get vertical stripes. Change the tile byte to change the pattern, or the palette to change only the shades.

<div data-lab="gameboy" data-preset="stripes"><a hidden href="https://circt.io/embed/v1/index.html?demo=gameboy&view=inspect&preset=stripes">Open this circuit on circt.io</a></div>

You can calculate the expected pixels in plain Ruby. Bit 7 is the leftmost pixel. Save this as `tile.rb` and run `ruby tile.rb`. It needs no gems.

```ruby
def shades(low, high, palette)
  7.downto(0).map do |bit|
    color = low[bit] | (high[bit] << 1)
    (palette >> (2 * color)) & 3
  end
end

row = shades(0x55, 0x55, 0xe6)
raise 'unexpected stripe pattern' unless row == [2, 3] * 4
raise 'reversed stripe pattern' unless shades(0xaa, 0xaa, 0xe6) == [3, 2] * 4
puts row.join(' ')
```

```text
2 3 2 3 2 3 2 3
```

The palette `$E6` turns color 0 into shade 2 and color 3 into shade 3. In the simulator, the first two pixels appear at dots 538 and 539 with the same shades. The second check uses `$AA`, which is the same pattern moved by one pixel. It would catch a mistake where the bits are read in the wrong order.

If the stripes don't appear in your own program, check these steps in order.

<a id="choose-a-checkpoint-in-the-data-path"></a>

| Step | What should happen |
| --- | --- |
| 1. Read the program | The first instruction loads `HL` with `$8000` |
| 2. Fill the tile | Sixteen bytes are written to video memory |
| 3. Set the palette | `$E6` is written to `$FF47` |
| 4. Turn on the screen | `$91` is written to `$FF40` |
| 5. Draw | The two shades alternate along the line |

<a id="joypad-wake-up-after-stop"></a>

## Wake the processor with a button

The `STOP` instruction halts the processor until a button is pressed. In this program, the processor stops, wakes up, loads `$5A` into `A` and halts. Watch the processor's clock enable and program counter before and after you press a button.

<div data-lab="gameboy" data-preset="stop"><a hidden href="https://circt.io/embed/v1/index.html?demo=gameboy&view=inspect&preset=stop">Open this circuit on circt.io</a></div>

The screen is off in this program, so step by dots. If you stepped by whole frames, you would miss the moment it wakes.

<a id="joypad-polling-and-vblank-interrupts"></a>

## Read the buttons

A program can't read all eight buttons at once. It selects either the direction buttons or the action buttons, then reads four bits, where 0 means pressed.

You can see this in a demo. [At this moment](https://circt.io/embed/v1/index.html?demo=gameboy&view=inspect&preset=palette&checkpoint=joypad), the processor has selected the directions and reads `$EE` while Right is held. If you hold A instead, it reads `$EF`, as if nothing were pressed, because A belongs to the other group. Another version of the program reads the buttons [once per frame](https://circt.io/embed/v1/index.html?demo=gameboy&view=inspect&preset=palette&checkpoint=frames), using the interrupt that the screen sends after it has finished drawing.

<a id="test-the-timer-control-register-in-ruby"></a>

## Test the timer in Ruby

The Game Boy's timer has a control register named TAC. Only its lowest three bits can be written, and the upper five always read as 1. This program writes 5 and reads the register back. Save it as `timer.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby timer.rb`. It needs the `circt-examples` gem.

```ruby
require 'circt/examples/gameboy'

timer = CIRCT::Examples::GameBoy::Timer.new('timer')
timer.set_input(:cpu_addr, 3)
timer.propagate
raise 'TAC reset' unless timer.get_output(:cpu_do) == 0xf8

{ cpu_sel: 1, cpu_wr: 1, cpu_di: 5, reset: 0, ce: 1 }.each do |pin, value|
  timer.set_input(pin, value)
end
[0, 1].each do |clk|
  timer.set_input(:clk_sys, clk)
  timer.propagate
end
timer.set_input(:cpu_wr, 0)
timer.propagate
raise 'TAC write' unless timer.get_output(:cpu_do) == 0xfd
puts format('wrote $05, read back $%02X', timer.get_output(:cpu_do))
```

```text
wrote $05, read back $FD
```

The [timer's source code](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/timer.rb) counts clock cycles and asks for an interrupt when it overflows. That takes many cycles to test, as the [full tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/timer_spec.rb) show.

<a id="game-boy-runner-and-cartridge-input"></a>

## Run a game

In the [workspace](../installation/dev-environment.md), run the built-in demo or a cartridge file of your own.

```sh
bundle exec circt examples gameboy --demo
bundle exec circt examples gameboy path/to/local.gb
```

Both use a compiled engine by default, which is needed to run real programs.

> [!NOTE]
> With `--mode ruby`, this command only advances counters and doesn't run any instructions. To test the hardware in Ruby, use the [processor and its components](../reference/game-boy.md#processor) directly.

You can also [open the Game Boy in the browser](https://circt.io/simulator/?runner=gameboy) and load a file there, or read the [Game Boy book](https://circt.io/books/game-boy/). There is a separate importer for an existing Verilog version of the Game Boy, `circt examples gameboy import`.

**Reference** · [Game Boy reference](../reference/game-boy.md)
