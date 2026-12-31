---
title: "Component library"
tags:
  - components
  - reference
  - ruby
---

The library has 57 ready-made components, from single gates to an ALU and a FIFO queue. Load them with `require 'circt/components'` and find them under `CIRCT::HDL`. You can test one on its own or [connect it inside your own component](../basics/ports-and-interfaces.md).

<a id="choose-another-part"></a>

## Choose a component

| Task | Start with | What to check |
| --- | --- | --- |
| Select one of four inputs | `Mux4` | The order of the inputs |
| Count leading zeros | `LZCount` | An input of all zeros, and the width of the count |
| Add two bytes | `RippleCarryAdder` | Carry and signed overflow |
| Store a partial result | `Register` | Whether reset or enable wins |
| Queue requests | `FIFO` | Empty, full, and wrapping around the end |

<a id="component-groups-and-pin-notation"></a>

## How to read the pin tables

The tables below list each component's pins at their default widths. A name on its own, such as `clk`, is one bit wide. A number after a colon is a width, so `a:8` is a pin named `a` that is eight bits wide. In Ruby code the pin name is `:a`, without the width.

- [Gates and bitwise logic](#gates-and-bitwise-logic) and [Routing and encoding](#routing-and-encoding)
- [Arithmetic](#arithmetic) and [Comparison and bit manipulation](#comparison-and-bit-manipulation)
- [Flip-flops and latches](#flip-flops-and-latches) and [Registers and counters](#registers-and-counters)
- [Memory and queues](#memory-and-queues)

## Gates and bitwise logic

The single-bit gates name their inputs `a0` and `a1`, while the byte-wide versions use `a` and `b`. `TristateBuffer` outputs zero when it is disabled. It doesn't model a disconnected (high-impedance) line, so handle that separately if your target needs it.

| Component | Inputs | Outputs |
| --- | --- | --- |
| `AndGate` `OrGate` `XorGate` `NandGate` `NorGate` `XnorGate` | `a0` `a1` | `y` |
| `NotGate` `Buffer` | `a` | `y` |
| `TristateBuffer` | `a` `en` | `y` |
| `BitwiseAnd` `BitwiseOr` `BitwiseXor` | `a:8` `b:8` | `y:8` |
| `BitwiseNot` | `a:8` | `y:8` |

## Routing and encoding

A mux passes one of several inputs to its output, and a demux sends one input to one of several outputs. The encoders return the position of the highest bit that is set. An input of zero and an input with only bit 0 set both give position 0, so use `valid` to tell them apart.

| Component | Inputs | Outputs |
| --- | --- | --- |
| `Mux2` | `a` `b` `sel` | `y` |
| `Mux4` | `a` `b` `c` `d` `sel:2` | `y` |
| `Mux8` | `in0` `in1` `in2` `in3` `in4` `in5` `in6` `in7` `sel:3` | `y` |
| `Demux2` | `a` `sel` | `y0` `y1` |
| `Demux4` | `a` `sel:2` | `y0` `y1` `y2` `y3` |
| `Encoder4to2` | `a:4` | `y:2` `valid` |
| `Encoder8to3` | `a:8` | `y:3` `valid` |
| `Decoder2to4` | `a:2` `en` | `y0` `y1` `y2` `y3` |
| `Decoder3to8` | `a:3` `en` | `y0` `y1` `y2` `y3` `y4` `y5` `y6` `y7` |

## Arithmetic

When `AddSub` subtracts, its `cout` means that a borrow occurred. When `Divider` is asked to divide by zero, it sets `div_by_zero` and outputs zero for both results. The [ALU guide](./combinational-logic.md#read-the-carry-and-overflow-flags) lists all 16 operations and explains the difference between carry and overflow.

| Component | Inputs | Outputs |
| --- | --- | --- |
| `HalfAdder` | `a` `b` | `sum` `cout` |
| `FullAdder` | `a` `b` `cin` | `sum` `cout` |
| `RippleCarryAdder` | `a:8` `b:8` `cin` | `sum:8` `cout` `overflow` |
| `Subtractor` | `a:8` `b:8` `bin` | `diff:8` `bout` `overflow` |
| `AddSub` | `a:8` `b:8` `sub` | `result:8` `cout` `overflow` `zero` `negative` |
| `IncDec` | `a:8` `inc` | `result:8` `cout` |
| `Multiplier` | `a:8` `b:8` | `product:16` |
| `Divider` | `dividend:8` `divisor:8` | `quotient:8` `remainder:8` `div_by_zero` |
| `ALU` | `a:8` `b:8` `op:4` `cin` | `result:8` `cout` `zero` `negative` `overflow` |

## Comparison and bit manipulation

Set `signed_cmp` high to compare two values as signed numbers. To make a value wider, use `SignExtend` for signed numbers, which copies the top bit, or `ZeroExtend` for unsigned numbers, which adds zeros. [Signals, widths and signed values](../basics/signals-and-types.md) explains how to select individual bits.

| Component | Inputs | Outputs |
| --- | --- | --- |
| `Comparator` | `a:8` `b:8` `signed_cmp` | `eq` `gt` `lt` `gte` `lte` |
| `ZeroDetect` | `a:8` | `zero` |
| `BarrelShifter` | `a:8` `shift:3` `dir` `arith` `rotate` | `y:8` |
| `BitReverse` | `a:8` | `y:8` |
| `PopCount` | `a:8` | `count:4` |
| `LZCount` | `a:8` | `count:4` `all_zero` |
| `SignExtend` `ZeroExtend` | `a:8` | `y:16` |

## Flip-flops and latches

A flip-flop changes on a clock edge, while `SRLatch` has no clock and responds whenever `en` is high. If both `s` and `r` are set on the latch, reset wins. The flip-flops differ in when their reset takes effect, which [Reset options](./sequential-logic.md#reset-options) explains.

| Component | Inputs | Outputs |
| --- | --- | --- |
| `DFlipFlop` `DFlipFlopAsync` | `d` `clk` `rst` `en` | `q` `qn` |
| `JKFlipFlop` | `j` `k` `clk` `rst` `en` | `q` `qn` |
| `TFlipFlop` | `t` `clk` `rst` `en` | `q` `qn` |
| `SRFlipFlop` | `s` `r` `clk` `rst` `en` | `q` `qn` |
| `SRLatch` | `s` `r` `en` | `q` `qn` |

## Registers and counters

`ShiftRegister` can take one bit at a time on `d_in` or a whole byte on `d`. If you ask for both at once, loading the byte wins. With `dir` low it shifts right, so the lowest bit appears on `d_out` first. For `Counter`, the [counter example](./sequential-logic.md#counter-rollover-and-load-priority) shows loading, holding and wrapping.

| Component | Inputs | Outputs |
| --- | --- | --- |
| `Register` | `d:8` `clk` `rst` `en` | `q:8` |
| `RegisterLoad` | `d:8` `clk` `rst` `load` | `q:8` |
| `ShiftRegister` | `d_in` `clk` `rst` `en` `dir` `load` `d:8` | `q:8` `d_out` |
| `Counter` | `clk` `rst` `en` `up` `load` `d:8` | `q:8` `tc` `zero` |
| `ProgramCounter` | `clk` `rst` `en` `load` `d:16` `inc:16` | `q:16` |
| `StackPointer` | `clk` `rst` `push` `pop` | `q:8` `empty` `full` |

## Memory and queues

By default the RAMs and the ROM hold 256 bytes, `RegisterFile` holds eight and the queues hold 16. The [memory guide](./memory-components.md) explains when reads and writes take effect and what to test at the limits.

| Component | Inputs | Outputs |
| --- | --- | --- |
| `ROM` | `addr:8` `en` | `dout:8` |
| `RAM` | `clk` `we` `addr:8` `din:8` | `dout:8` |
| `DualPortRAM` | `clk` `we_a` `we_b` `addr_a:8` `addr_b:8` `din_a:8` `din_b:8` | `dout_a:8` `dout_b:8` |
| `RegisterFile` | `clk` `we` `waddr:3` `raddr1:3` `raddr2:3` `wdata:8` | `rdata1:8` `rdata2:8` |
| `FIFO` | `clk` `rst` `wr_en` `rd_en` `din:8` | `dout:8` `empty` `full` `count:5` `wr_ptr:4` `rd_ptr:4` |
| `Stack` | `clk` `rst` `push` `pop` `din:8` | `dout:8` `empty` `full` `sp:5` |

<a id="inspect-port-metadata-in-ruby"></a>

## List a component's ports in Ruby

The tables above show default widths. To list the ports of any component yourself, save this as `ports.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby ports.rb`. Change the names in the first list to look at other parts.

```ruby
require 'circt/components'

%w[FullAdder RegisterFile].each do |name|
  part = CIRCT::HDL.const_get(name, false)
  puts name
  part._ports.each do |pin|
    puts "  #{pin.direction} #{pin.name} (#{pin.width})"
  end
end

ports = CIRCT::HDL::Register._ports(width: 16)
raise 'width mismatch' unless ports.find { |pin| pin.name == :q }.width == 16
```

```text
FullAdder
  in a (1)
  in b (1)
  in cin (1)
  out sum (1)
  out cout (1)
RegisterFile
  in clk (1)
  in we (1)
  in waddr (3)
  in raddr1 (3)
  in raddr2 (3)
  in wdata (8)
  out rdata1 (8)
  out rdata2 (8)
```

`_ports` reports the default widths unless you pass parameters. The last two lines pass `width: 16` and check that the register's output becomes 16 bits wide. This is a convenient way to explore the library, but the method isn't a stable API, so avoid relying on it in your own designs and tests.

<a id="cross-checking-zero-detection-with-population-count"></a>

## Use two components together

`PopCount` counts how many bits of a byte are 1, and `ZeroDetect` reports whether all of them are 0. The two should always agree: the zero flag is 1 exactly when the count is 0. This program checks that for all 256 byte values. Save it as `library.rb` and run `ruby library.rb`.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Input</span><small>One unsigned byte</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Parallel logic</span><small>PopCount and ZeroDetect</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Outputs</span><small>Four-bit count and one-bit flag</small></div>
  </div>
</figure>

```ruby
require 'circt/components'

count = CIRCT::HDL::PopCount.new('count')
empty = CIRCT::HDL::ZeroDetect.new('empty')
256.times do |byte|
  [count, empty].each do |part|
    part.set_input(:a, byte)
    part.propagate
  end
  n = count.get_output(:count)
  raise 'wrong count' unless n == byte.digits(2).sum
  raise 'wrong flag' unless empty.get_output(:zero) == (n.zero? ? 1 : 0)
end
puts '256 values passed'
```

```text
256 values passed
```

Here the test supplies the same value to both components. In a larger design you would connect one input port to both of them, as shown in [Ports and interfaces](../basics/ports-and-interfaces.md).

<a id="design-a-controller"></a>

## Next steps

To decide what happens and when, for example to start a read, wait for the response and then store it, use a [state machine](./state-machines.md). The book [From Digital Logic to an 8-bit CPU](https://circt.io/books/cpu8/) builds a processor from parts like these.

**Reference** · [Component behavior](../reference/components.md)
