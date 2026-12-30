---
title: "Game Boy cartridges"
tags:
  - reference
  - gameboy
  - ruby
---

The [Game Boy](./game-boy.md) can address 32 KiB of cartridge ROM. Larger cartridges contain a chip, called a **mapper** or MBC, that switches between parts of the ROM. These parts are called **banks** and are 16 KiB each. A program chooses a bank by writing to an address in the ROM.

Bytes `$0147` to `$0149` of the ROM say which mapper the cartridge has, and how large its ROM and RAM are.

> [!WARNING]
> There is Ruby hardware for each of the mappers below, but that doesn't mean that every way of running a game supports them. The [native engines](https://github.com/circtio/circt-runtime/blob/main/ir/common/gameboy_bus.rs#L41-L72) switch ROM banks only for MBC1, which has the types `$01` to `$03`. The [browser](./web-simulator-game-boy.md#buttons-and-cartridges) also supports only MBC1 and cartridges without a mapper.

## MBC1

| Write to | What it does |
| --- | --- |
| `$0000–$1FFF` | `$A` turns the RAM on. Anything else turns it off. |
| `$2000–$3FFF` | Sets the lower five bits of the ROM bank. 0 is treated as 1. |
| `$4000–$5FFF` | Sets the upper two bits |
| `$6000–$7FFF` | Chooses the mode |

| Mode | ROM at `$0000` | ROM at `$4000` | RAM bank |
| --- | --- | --- | --- |
| 0 | Bank 0 | Upper bits × 32 + lower bits | 0 |
| 1 | Bank "upper bits × 32" | Upper bits × 32 + lower bits | Upper bits |

This example uses the [mapper](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/mappers/mbc1.rb) alone. It writes 0 to the lower bits, 2 to the upper bits, and chooses mode 1. Because 0 becomes 1, the two halves of the ROM show banks 64 and 65.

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
puts "ROM #{banks[0]} and #{banks[1]}, RAM #{banks[2]}"
```

```text
ROM 64 and 65, RAM 2
```

<a id="mbc2-mbc3-and-mbc5"></a>

## Other mappers

| Mapper and types | Write to | What it does |
| --- | --- | --- |
| [MBC2](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/mappers/mbc2.rb), `05–06` | `$0000–$3FFF`, with address bit 8 = 0 | Turns the RAM on or off |
| | `$0000–$3FFF`, with address bit 8 = 1 | Sets the ROM bank, 4 bits. 0 becomes 1. |
| [MBC3](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/mappers/mbc3.rb), `0F–13` | `$0000–$1FFF` | Turns RAM and clock on or off |
| | `$2000–$3FFF` | Sets the ROM bank, 7 bits |
| | `$4000–$5FFF` | Chooses RAM bank 0–3, or a clock register `08–0C` |
| | `$6000–$7FFF` | 0 and then 1 copies the current time, so that it can be read |
| [MBC5](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/mappers/mbc5.rb), `19–1E` | `$0000–$1FFF` | Turns the RAM on or off |
| | `$2000–$2FFF` | Sets the lower 8 bits of the ROM bank. 0 is allowed. |
| | `$3000–$3FFF` | Sets the ninth bit |
| | `$4000–$5FFF` | Sets the RAM bank, 4 bits. Bit 3 also controls the rumble motor. |

MBC2 has its own RAM of 512 × 4 bits. MBC3 also has a mode for larger cartridges, called MBC30.

### The clock in MBC3

The clock counts seconds, minutes, hours and days while `ce_32k` receives pulses. To set it to the time on your computer, write the Unix time in seconds to bits 31–0 of `rtc_time`, and change bit 32 to show that there is a new value. The [clock tests](https://github.com/circtio/circt-workspace/blob/main/spec/examples/gameboy/hdl/mappers/mbc3_spec.rb) show how.
