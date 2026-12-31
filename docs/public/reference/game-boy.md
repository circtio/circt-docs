---
title: "Game Boy reference"
tags:
  - reference
  - gameboy
  - ruby
---

This page describes the Game Boy model: its pins, memory map, processor, interrupts, buttons, timer and serial link, and the ways to run it. Two parts have pages of their own: [display and sound](./game-boy-display-and-sound.md) and [cartridges](./game-boy-cartridges.md).

To see it run first, read [Game Boy system](../showcase/game-boy-implementation.md) or the [Game Boy book](https://circt.io/books/game-boy/).

The model has two layers. The [core](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gb.rb) contains the processor, memory, timer, display and sound. The [wrapper](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gameboy.rb) adds the buttons and the connections to the outside. The cartridge itself isn't part of it, so your program has to supply its contents.

<a id="board-pins-and-clock-units"></a>

## Pins and clocks

| Pin | Direction and width | Meaning |
| --- | --- | --- |
| `clk_sys`, `reset` | In, 1 each | Clock and reset. Reset is active when 1. |
| `speedup` | In, 1 | 1 lets the processor run on every clock cycle, 0 on every eighth |
| `is_gbc`, `is_sgb` | In, 1 each | Turn on Game Boy Color or Super Game Boy mode, which are [incomplete](#what-is-missing-for-color-and-super-game-boy) |
| `joystick` | In, 8 | Buttons. A **0** means pressed, so use `$FF` for no button. |
| `boot_rom_addr`, `boot_rom_do` | Out and in, 8 each | Address and byte of the boot ROM |
| `ext_bus_a15`, `ext_bus_addr` | Out, 1 and 15 | Together, the cartridge address |
| `cart_rd`, `cart_wr` | Out, 1 each | The cartridge is being read or written |
| `cart_di`, `cart_do` | Out and in, 8 each | The byte written to, or read from, the cartridge |
| `lcd_ce`, `lcd_clkena` | Out, 1 each | Display clock, and "there is a pixel now" |
| `lcd_data_gb`, `lcd_data` | Out, 2 and 15 | The pixel as a shade of gray, or as a color |
| `lcd_mode`, `lcd_on`, `lcd_vsync` | Out, 2, 1 and 1 | [What the display is doing](./game-boy-display-and-sound.md#display-modes), whether it's on, and the start of a frame |
| `audio_l`, `audio_r` | Out, 16 each | Left and right sound |

These units of time appear throughout the documentation. "DMG" is the original Game Boy.

| Unit | Length |
| --- | --- |
| Dot | One display clock cycle, at 4,194,304 per second |
| T-state | One processor clock cycle, usually the same as a dot |
| Machine cycle | Four T-states |
| Line | 456 dots |
| Frame | 154 lines or 70,224 dots, about 59.73 per second |

> [!NOTE]
> The [imported version](#ways-to-run-it) of the Game Boy needs eight clock cycles for each dot, and the handwritten one needs one. Convert to dots before you compare two traces.

<a id="memory-and-devices"></a>

## Memory map

| Addresses | Contents |
| --- | --- |
| `$0000–$00FF` | Boot ROM at first. After a write to `$FF50`, the cartridge. |
| `$0100–$3FFF` | Cartridge ROM, first part. Programs start at `$0100`. |
| `$4000–$7FFF` | Cartridge ROM, second part. Larger cartridges [can switch it](./game-boy-cartridges.md). |
| `$8000–$97FF` | Shapes of the tiles |
| `$9800–$9BFF`, `$9C00–$9FFF` | Two maps with 32 × 32 tiles |
| `$A000–$BFFF` | Cartridge RAM |
| `$C000–$DFFF` | Main RAM |
| `$E000–$FDFF` | The same RAM again |
| `$FE00–$FE9F` | Position and appearance of 40 sprites, called OAM |
| `$FEA0–$FEFF` | Nothing |
| `$FF00` | [Buttons](#buttons) |
| `$FF01–$FF02` | [Serial link](#serial-link) |
| `$FF04–$FF07` | [Timer](#timer) |
| `$FF0F` | Pending [interrupts](#interrupts-and-sleep) (IF) |
| `$FF10–$FF3F` | [Sound](./game-boy-display-and-sound.md#sound) |
| `$FF40–$FF4B` | [Display](./game-boy-display-and-sound.md#display-registers) |
| `$FF4D`, `$FF4F`, `$FF68–$FF6C`, `$FF76–$FF77` | Game Boy Color only |
| `$FF80–$FFFE` | 127 bytes of fast RAM |
| `$FFFF` | Enabled interrupts (IE) |

Reading an address where there is nothing returns `$FF`.

The boot ROM ends by writing to `$FF50`, and the processor then continues in the cartridge at `$0100`. If a cartridge doesn't start, check that `cart_rd` is 1 and the address is `$0100` at that moment, and then that `cart_do` has the right byte. You can [open the demo at this step](https://circt.io/embed/v1/index.html?demo=gameboy&view=inspect&preset=palette&checkpoint=handoff).

<a id="sm83-instruction-execution"></a>

## Processor

The processor is called [SM83](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/cpu/sm83.rb). It's an eight-bit processor similar to the Z80.

| Registers | Use |
| --- | --- |
| A | Results of calculations |
| F | Flags: bit 7 is zero (Z), 6 is subtraction (N), 5 is a carry out of the lower half of a byte (H), and 4 is carry (C) |
| B, C, D, E, H, L | General use. The pairs BC, DE and HL can hold an address or a 16-bit number. |
| SP | Stack, which grows downwards |
| PC | Address of the next instruction |

In this documentation, `(HL)` means the byte in memory at the address in HL. Two-byte numbers in a program have the low byte first.

To follow the processor, look at these outputs:

| Output | Shows |
| --- | --- |
| `debug_pc`, `debug_sp`, `debug_acc`, `debug_f`, `debug_b` to `debug_l` | Registers |
| `debug_ir` | The current instruction |
| `debug_m_cycle`, `debug_t_state`, `debug_clken` | The position within the instruction |
| `debug_halt_n` | 0 while the processor is asleep |
| `debug_bus_a`, `debug_bus_b`, `debug_alu_op`, `debug_alu_result`, `debug_alu_flags`, `debug_save_alu` | The calculation, and whether its result is stored |

> [!NOTE]
> The source folder also contains separate files for registers, ALU and instruction decoding. They are for tests. The Game Boy itself uses only `sm83.rb`.

<a id="opcode-groups"></a>

### Instruction codes

| First byte | Instructions |
| --- | --- |
| `00–3F` | Load 16-bit and immediate values, load through BC, DE or HL, add or subtract 1, rotate A, adjust a decimal number, relative jumps, NOP and STOP |
| `40–7F` | Copy one register to another. Bits 5–3 are the destination and bits 2–0 the source. `76` is HALT. |
| `80–BF` | ADD, ADC, SUB, SBC, AND, XOR, OR or CP, chosen by bits 5–3. Bits 2–0 are the source. |
| `C0–FF` | Jumps, calls and returns, PUSH and POP, calculations with an immediate value, other loads, DI and EI |
| `CB`, then a second byte | Rotate, shift, and test, clear or set one bit |

Sources and destinations are numbered in this order, starting with 0: B, C, D, E, H, L, (HL), A.

In the second byte after `CB`, bits 7–6 choose rotate or shift, BIT, RES or SET. Bits 5–3 give the bit number, or the kind of rotation: RLC, RRC, RL, RR, SLA, SRA, SWAP or SRL. Bits 2–0 are the register.

These bytes aren't instructions: `D3 DB DD E3 E4 EB EC ED F4 FC FD`. If the processor reads one, it stops until the next reset. That usually means that it jumped to a wrong address.

<a id="read-and-write-timing"></a>

### Timing

| Instruction | Machine cycles |
| --- | --- |
| `CB` instruction on a register | 2 |
| `CB` BIT on `(HL)` | 3 |
| Other `CB` instruction on `(HL)` | 4 |
| Conditional JR, CALL, RET, when the condition is false | 2, 3, 2 |
| The same, when it's true | 3, 6, 5 |

If you connect your own memory, keep the byte that is read stable until T-state 3 has finished. `wr_n` is active for *two* T-states, so store each write only once.

This example runs three instructions that load 15, add 1 and store the result at `$C000`. It records what the processor writes. [Run the examples](../installation/getting-started.md#run-the-examples) explains how to run it.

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
writes.each { |address, value| puts format('$%04X = $%02X', address, value) }
```

```text
$C000 = $10
```

Adding 1 to 15 carries into the upper half of the byte, so only the flag H is set.

## Interrupts and sleep

An interrupt makes the processor stop what it's doing and run a handler. If several are waiting, the one with the lowest number goes first.

| Bit | Source | Handler |
| ---: | --- | --- |
| 0 | The display has finished a picture (VBlank) | `$0040` |
| 1 | The display has reached a chosen point (STAT) | `$0048` |
| 2 | Timer | `$0050` |
| 3 | Serial transfer finished | `$0058` |
| 4 | Button pressed | `$0060` |

An interrupt happens when its bit is set in both IF (`$FF0F`) and IE (`$FFFF`) and interrupts are turned on. It takes five machine cycles, saves the return address and turns interrupts off. RETI returns and turns them on again.

- **EI** turns interrupts on, but only after the instruction that follows it. **DI** turns them off at once.
- **HALT** sleeps until an interrupt is waiting. If interrupts are off, the processor wakes up without calling the handler. If one is already waiting at that moment, the byte after HALT can be read twice, which is a well-known bug of the original hardware.
- **STOP** sleeps until a button is pressed, as in [this example](../showcase/game-boy-implementation.md#wake-the-processor-with-a-button).

<a id="joypad-selection"></a>

## Buttons

A program reads the buttons from `$FF00`, four at a time. To read the arrows, it writes 0 to bit 4, and to read the others, 0 to bit 5. In the result, a **0** in bits 3–0 means that a button is pressed.

| Button | Number | Group | Bit | In the browser | In the terminal |
| --- | ---: | --- | ---: | --- | --- |
| Right | 0 | Arrows | 0 | → | → |
| Left | 1 | Arrows | 1 | ← | ← |
| Up | 2 | Arrows | 2 | ↑ | ↑ |
| Down | 3 | Arrows | 3 | ↓ | ↓ |
| A | 4 | Others | 0 | Z or A | A or Z |
| B | 5 | Others | 1 | X or S | S or X |
| Select | 6 | Others | 2 | Shift or Backspace | Backspace |
| Start | 7 | Others | 3 | Enter | Enter |

For example, if Right is pressed and the arrows are selected, the program reads `$EE`. If only A is pressed, it reads `$EF`.

To press a button in a test, use its number: call `board.runner.inject_key(0)`, run some cycles with `board.run_steps(clocks)`, and then call `board.runner.release_key(0)`. In the browser, click the screen first.

<a id="timer-and-serial-link"></a>

## Timer

| Address | Name | Use |
| --- | --- | --- |
| `$FF04` | DIV | Goes up every 256 clock cycles. Writing any value sets it to 0. |
| `$FF05` | TIMA | The timer itself |
| `$FF06` | TMA | The value to start again from after an overflow |
| `$FF07` | TAC | Bit 2 turns the timer on. Bits 1–0 choose the speed. |

| TAC bits 1–0 | Clock cycles for each step | Steps per second |
| --- | ---: | ---: |
| `00` | 1,024 | 4,096 |
| `01` | 16 | 262,144 |
| `10` | 64 | 65,536 |
| `11` | 256 | 16,384 |

When TIMA goes past `$FF`, it becomes 0. Four clock cycles later it takes the value of TMA and requests an interrupt. A write to TIMA within those four cycles cancels the interrupt.

This example starts the timer at `$FF`, with `$42` as the value to start again from. It prints TIMA and the interrupt signal for each clock cycle, starting when TIMA becomes 0.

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
samples[wrap, 6].each { |value, irq| puts format('TIMA $%02X  interrupt %d', value, irq) }
```

```text
TIMA $00  interrupt 0
TIMA $00  interrupt 0
TIMA $00  interrupt 0
TIMA $00  interrupt 0
TIMA $42  interrupt 1
TIMA $42  interrupt 0
```

### Serial link

The [serial link](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/link.rb) sends the byte at `$FF01`, one bit at a time. Writing `$81` to `$FF02` starts a transfer that uses the Game Boy's own clock. Each bit takes 512 clock cycles, and an interrupt follows the eighth. No other Game Boy is connected in this model, so the byte received is always `$FF`.

<a id="runner-and-lcd-capture"></a>

## Ways to run it

There are two versions of the hardware. The **handwritten** one is the Ruby code described here. The **imported** one is a conversion of an existing Verilog and VHDL project. You have to [import it](./cli.md#import-the-game-boy) first, and then pass its folder with `--source`.

For a quick check in the [workspace](../installation/getting-started.md#get-the-workspace), run this. The screen may still be empty at the end.

```sh
bundle exec circt examples gameboy --demo --headless --cycles 1000
```

Use `--pop` for a game, or give the path of a `.gb` file as the last argument. The [command-line reference](./cli.md#game-boy) lists all options.

| Options | What runs |
| --- | --- |
| `--mode ir --sim compile` (default) | The handwritten hardware on a native engine. `interpret` and `jit` also work. |
| `--mode verilog --use-rhdl-source` | The handwritten hardware on Verilator |
| `--mode verilog --source DIR` | The imported hardware on Verilator |
| `--mode circt --source DIR` | The imported hardware on Arcilator |
| `--mode ruby` | No hardware at all, only a placeholder that counts cycles |

> [!WARNING]
> [`HeadlessRunner`](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/runners/headless_runner.rb) uses the placeholder unless you pass `mode: :ir, sim: :compile`. It never runs your program.

With `HeadlessRunner`, load a cartridge, reset, run some steps, and then read `cpu_state`, `cycle_count`, `frame_count` or `read_framebuffer`. Close the runner when you have finished. To draw a frame in the terminal, use `render_ascii`, `render_braille` or `render_color` of the [display renderer](https://github.com/circtio/circt-workspace/blob/main/examples/gameboy/utilities/renderers/lcd_renderer.rb).

To compare two engines, compare the bytes of the same frame, and not a picture from the terminal.

You can also use the [Game Boy in the browser](./web-simulator-game-boy.md).

<a id="integration-coverage"></a>

### Tests

The [display test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/ppu/scanout_spec.rb) checks all 160 × 144 pixels of a simple picture. The [game test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/import/gameplay_spec.rb) plays through level 1 of Prince of Persia, with ten key presses, and compares 17 screens. This is only one game, so others may still show problems. If a test fails, look for the first difference in PC, cartridge bank, buttons or display line, before you compare pictures.

<a id="color-and-super-game-boy-limits"></a>

## What is missing for Color and Super Game Boy

The model was tested as an original Game Boy. Parts of the Color hardware are there, but a Color game can't be expected to work.

| Feature | State |
| --- | --- |
| Double speed (`$FF4D`), second bank of video memory (`$FF4F`), color palettes (`$FF68–$FF6B`), sound monitor (`$FF76–$FF77`) | Included |
| Fast copying to video memory (`$FF51–$FF55`) | Exists as a separate part, but isn't connected |
| Switching banks of main RAM (`$FF70`) | Missing |
| Super Game Boy borders, several players and sound | Missing |

For the original hardware, see [Pan Docs](https://gbdev.io/pandocs/).

<a id="pixel-processor-and-dma"></a>
<a id="lcd-registers"></a>
<a id="line-boundaries-and-interrupts"></a>
<a id="audio-channels-and-mixer"></a>

Display and sound are described in [Game Boy display and sound](./game-boy-display-and-sound.md).

<a id="cartridge-banking"></a>
<a id="mbc1"></a>
<a id="mbc2-mbc3-and-mbc5"></a>

Cartridges are described in [Game Boy cartridges](./game-boy-cartridges.md).
