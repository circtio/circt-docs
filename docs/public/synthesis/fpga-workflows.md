---
title: "Run a design on an FPGA"
tags:
  - synthesis
  - fpga
  - ruby
---

An FPGA is a chip whose logic you can configure. To run a design on one, you export Verilog from Ruby and give it to the FPGA vendor's tools, or to an open-source toolchain. Those tools also need to know which chip and pins your board uses. This guide takes a blinking LED through the whole process.

<a id="drive-an-led-from-a-counter-bit"></a>

## Blink an LED with a counter

A board's clock is far too fast to see, so this design counts clock edges and connects the LED to the counter's highest bit. That bit changes much more slowly than the clock.

The test uses a four-bit counter, which goes through its whole range in 16 edges. The exported version uses 24 bits. After [compiler setup](../installation/dev-environment.md), save this as `blink.rb` and run `bundle exec ruby blink.rb`.

<!-- test:compiled -->
```ruby
require 'circt/dsl'
require 'circt/core'

def blinker(bits)
  Class.new(CIRCT::SequentialComponent) do
    include CIRCT::DSL::Behavior
    include CIRCT::DSL::Sequential
    input :clk
    input :rst
    wire :count, width: bits
    output :led

    sequential clock: :clk, reset: :rst, reset_kind: :sync,
               reset_values: { count: 0 } do
      count <= count + lit(1, width: bits)
    end
    behavior { led <= count[bits - 1] }
  end
end

dut = blinker(4).new('test')
17.times do |n|
  dut.set_input(:rst, n.zero? ? 1 : 0)
  [0, 1].each do |level|
    dut.set_input(:clk, level)
    dut.propagate
  end
  raise "cycle #{n}" unless dut.get_output(:led) == ((n >> 3) & 1)
end

design = CIRCT.compile(blinker(24), frontend: :ruby, top: 'Blink')
File.write('Blink.v', CIRCT::Codegen.verilog(design))
puts 'Wrote Blink.v'
design.interface.each { |pin| puts "#{pin.direction} #{pin.name} (#{pin.width})" }
```

```text
Wrote Blink.v
in clk (1)
in rst (1)
out led (1)
```

The exported module, `Blink`, has a clock, a synchronous reset that is active when high, and one LED output. With a 12 MHz clock, the LED goes through one full on-and-off cycle every 16,777,216 edges, or about 1.4 seconds.

<a id="board-constraints-and-synthesis"></a>

## Build it for your board

1. **Choose the device.** Select the exact chip, package and speed grade. Add `Blink.v` and set `Blink` as the top module.
2. **Describe the clock and pins.** Connect `clk` to the board's oscillator pin and enter its real period, which is 83.33 ns for 12 MHz. Take the pins and voltage standards for the reset and LED from your board's schematic.
3. **Check the reset and LED.** The design expects a reset that changes in step with the clock. A push button doesn't, so add synchronization and debouncing between the button and the design. Also check whether your LED lights on a high or a low signal.
4. **Synthesize.** The report should show 24 bits of state, an adder and a connection to the LED. Read any warnings about clocks, paths without constraints, memories and undriven pins.
5. **Place and route.** Check that the timing requirements are met, then create the bitstream and program the board.

<a id="diagnose-clock-reset-and-pin-assignments"></a>

## If the LED doesn't blink

- **Is the design stuck in reset, or only slow?** Connect the LED to a lower counter bit. If it then blinks quickly, the clock and reset are working.
- **Is the clock arriving?** Check that the oscillator is connected to the pin you chose.
- **Is reset being released?** Remember that this reset is active when high.
- **Is the speed wrong?** Compare the blink period with your board's actual clock frequency.

The Ruby test checks only the logic. Problems with pins, voltages or timing show up only in the FPGA tools or on the board.

**Reference** · [Import and export formats](../reference/export.md)
