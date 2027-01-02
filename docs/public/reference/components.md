---
title: "Component behavior"
tags:
  - reference
  - components
  - ruby
---

This page describes exactly how each part of the component library behaves: which control wins when two are active, what the flags mean and when values change. For a list of pins, see the [component tables](../components/index.md). Load the library with `require 'circt/components'`.

[Run the examples](../installation/getting-started.md#run-the-examples) explains how to run the code on this page. One example, near the end of the ALU section, also needs the compiler and the native gate interpreter.

## Parameters and fixed widths

When you create a component, give it a name first and then any parameters. This program makes a 12-bit register and a 12-bit multiplier, whose result is 24 bits wide.

> [!WARNING]
> A keyword that a component doesn't know can be ignored without an error. `Counter`, for example, always has eight bits, so passing it a width does nothing. Check `parameter_values` or the width of the actual wires. For a wider counter, write your own [clocked block](./ruby-dsl.md#clocked-behavior).

```ruby
require 'circt/components'

reg = CIRCT::HDL::Register.new('payload', width: 12)
mul = CIRCT::HDL::Multiplier.new('area', width: 12)
raise 'register' unless reg.outputs.fetch(:q).width == 12
raise 'product' unless mul.outputs.fetch(:product).width == 24
puts mul.parameter_values.map { |name, value| "#{name} #{value}" }
```

```text
width 12
product_width 24
```

| Component | Parameters | Default |
| --- | --- | --- |
| Muxes and demuxes | `width:` | 1 |
| `ProgramCounter` | `width:` | 16 |
| Bitwise operators, multi-bit arithmetic, `Register`, `BitReverse`, `ZeroDetect` | `width:` | 8 |
| `Multiplier` | `width:`, and `product_width:` which is twice as wide | 8 and 16 |
| `PopCount`, `LZCount` | `width:`, and `out_width:` which is just wide enough to count every bit | 8 and 4 |
| `SignExtend`, `ZeroExtend` | `in_width:` and `out_width:` | 8 and 16 |
| `StackPointer` | `width:`, and `initial_rhdl:` for the value after reset | 8 and all ones |
| `ROM` | `contents:` | Empty |

Everything else has a fixed size. If you need a different amount of memory or more read ports, declare your own [memory](../components/memory-components.md#define-a-smaller-memory).

<a id="scalar-gates"></a>

## Single-bit gates

`Buffer` copies its input and `NotGate` inverts it. `TristateBuffer` passes its input while it's enabled and outputs zero when it isn't. If several of them could drive one wire, you have to choose between them yourself.

| Gate | Its output is 1 when |
| --- | --- |
| `AndGate` | Both inputs are 1 |
| `OrGate` | At least one is 1 |
| `XorGate` | Exactly one is 1 |
| `NandGate` | At least one is 0 |
| `NorGate` | Both are 0 |
| `XnorGate` | Both are the same |

These six gates always have two inputs, `a0` and `a1`. For more, it's usually simpler to write an expression in a `behavior` block, like this one with three inputs.

```ruby
require 'circt/dsl'
require 'circt/test'

class Transfer < CIRCT::Component
  input :valid
  input :ready
  input :grant
  output :fire

  behavior do
    fire <= valid & ready & grant
  end
end

tests = 8.times.map do |n|
  { inputs: { valid: n[0], ready: n[1], grant: n[2] },
    outputs: { fire: n == 7 ? 1 : 0 } }
end
CIRCT::Test.check(Transfer.new('link'), tests)
```

## Bitwise operations

These work on each bit of a word separately. The examples use `a = 0xf0` and `b = 0xaa`.

| Component | Example result |
| --- | --- |
| `BitwiseAnd` | `0xa0` |
| `BitwiseOr` | `0xfa` |
| `BitwiseXor` | `0x5a` |
| `BitwiseNot`, which uses only `a` | `0x0f` |

## Routing and encoding

These components choose or number signals. Selectors count from zero.

| Component | What it does |
| --- | --- |
| `Mux2`, `Mux4` | `sel` chooses `a`, `b`, `c` or `d`, in that order. |
| `Mux8` | `sel` chooses `in0` to `in7`. For any other number of inputs, use [`case_select`](../components/combinational-logic.md#select-an-operation). |
| `Demux2`, `Demux4` | The selected output takes the value of `a`, and the others are zero. |
| `Decoder2to4`, `Decoder3to8` | While `en` is 1, the output numbered `a` is 1 and the others are 0. While `en` is 0, all outputs are 0. |
| `Encoder4to2`, `Encoder8to3` | Outputs the position of the highest bit that is 1. `valid` is 0 if there isn't one. |

This test connects an encoder to a decoder, so that only the highest-priority device is chosen. When nobody makes a request, `valid` turns the decoder off. Without that, device 0 would be chosen by mistake.

```ruby
require 'circt/components'

encoder = CIRCT::HDL::Encoder4to2.new('requests')
decoder = CIRCT::HDL::Decoder2to4.new('grant')
CIRCT::Component.connect(encoder.outputs.fetch(:y), decoder.inputs.fetch(:a))
CIRCT::Component.connect(encoder.outputs.fetch(:valid), decoder.inputs.fetch(:en))

16.times do |requests|
  encoder.set_input(:a, requests)
  encoder.propagate
  decoder.propagate
  grant = 4.times.sum { |i| decoder.get_output(:"y#{i}") << i }
  winner = requests.zero? ? 0 : 1 << (requests.bit_length - 1)
  raise "request #{requests}" unless grant == winner
end
```

## Shifts, extension and counts

[`BarrelShifter`](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/combinational/barrel_shifter.rb) moves the bits of a byte by 0 to 7 places. `dir = 0` moves them left and `dir = 1` moves them right. The other two controls decide what fills the empty places.

| Controls | Empty places are filled with | `0x81` moved right by two |
| --- | --- | --- |
| `rotate = 0`, `arith = 0` | Zeros | `0x20` |
| `rotate = 0`, `arith = 1` | Copies of the sign bit when moving right, zeros when moving left | `0xe0` |
| `rotate = 1` | The bits that fell off the other end | `0x60` |

The other components in this group are simpler.

| Component | What it does |
| --- | --- |
| `BitReverse` | Reverses the order of the bits |
| `SignExtend` | Makes a signed value wider by copying its top bit. `0x81` becomes `0xff81`. |
| `ZeroExtend` | Makes an unsigned value wider by adding zeros. `0x81` becomes `0x0081`. |
| `ZeroDetect` | Sets `zero` when every bit is 0 |
| `PopCount` | Counts the bits that are 1 |
| `LZCount` | Counts the zeros before the first 1, starting from the top. If there is no 1, it returns the width and sets `all_zero`. |

To make a value narrower, use a [bit range](../basics/signals-and-types.md), so that anyone reading the code can see which bits you dropped.

## Arithmetic and comparison

If a result doesn't fit, it wraps around, and a flag tells you. `cout` (carry out) and `bout` (borrow out) are for unsigned numbers, while `overflow` is for signed ones. [Read the carry and overflow flags](../components/combinational-logic.md#read-the-carry-and-overflow-flags) explains the difference with examples.

| Component | Result and flags |
| --- | --- |
| `HalfAdder` | Adds two bits. The carry is 1 when both are 1. |
| `FullAdder` | Adds [two bits and a carry](../components/combinational-logic.md#add-three-bits). The carry out is 1 when at least two inputs are 1. |
| `RippleCarryAdder` | Adds `a + b + cin`. `overflow` is set when both inputs have the same sign and the result has the other. |
| `Subtractor` | Calculates `a - b - bin`. `bout` is set when the true answer is below zero. `overflow` is set when the inputs have different signs and the result's sign differs from `a`. |
| `AddSub` | Adds when `sub` is 0 and subtracts when it's 1. When subtracting, `cout` means borrow. Also sets `zero`, `negative` and `overflow`. |
| `IncDec` | Adds one when `inc` is 1 and subtracts one when it's 0. `cout` is set when the value wraps around. |
| `Multiplier` | Multiplies unsigned numbers. The result is twice as wide, so it always fits. |
| `Divider` | Divides unsigned numbers. Dividing by zero sets `div_by_zero` and gives zero for both results. |
| `Comparator` | Compares unsigned numbers when `signed_cmp` is 0 and signed ones when it's 1. `gte` and `lte` are also set when the values are equal. |

This test compares `0xff` with 1. The first is larger when the bytes are unsigned and smaller when they are signed.

```ruby
require 'circt/components'
require 'circt/test'

cmp = CIRCT::HDL::Comparator.new('cmp')
CIRCT::Test.check(cmp, [
  { inputs: { a: 0xff, b: 1, signed_cmp: 0 }, outputs: { gt: 1, eq: 0, lt: 0 } },
  { inputs: { signed_cmp: 1 }, outputs: { gt: 0, eq: 0, lt: 1 } }
])
```

<a id="alu-flag-contract"></a>

## ALU operations and flags

Choose an [ALU](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/arithmetic/alu.rb) operation with a constant such as `CIRCT::HDL::ALU::OP_ADD`. Every operation sets `zero` if the result is 0 and `negative` if its top bit is 1. Only `ADD`, `SUB`, `INC` and `DEC` can set `overflow`. The meaning of `cout` depends on the operation.

| `op` | Name after `OP_` | Result | `cout` |
| --- | --- | --- | --- |
| 0 | `ADD` | `a + b + cin` | Carry |
| 1 | `SUB` | `a - b - cin` | Borrow |
| 2–4 | `AND`, `OR`, `XOR` | Bitwise operation on `a` and `b` | 0 |
| 5 | `NOT` | `a` with every bit inverted | 0 |
| 6 | `SHL` | `a` shifted left | Top bit of `a` |
| 7–8 | `SHR`, `SAR` | `a` shifted right, filling with zeros or with the sign bit | Bottom bit of `a` |
| 9 | `ROL` | `a` rotated left | Top bit of `a` |
| 10 | `ROR` | `a` rotated right | Bottom bit of `a` |
| 11 | `MUL` | Low half of the unsigned product | 1 if the high half isn't zero |
| 12–13 | `DIV`, `MOD` | Unsigned quotient or remainder, or 0 when dividing by zero | 1 when dividing by zero |
| 14 | `INC` | `a + 1` | 1 if `a` was all ones |
| 15 | `DEC` | `a - 1` | 1 if `a` was zero |

The number of places to shift is `b` modulo the width, so shifting a byte by 8 does nothing.

> [!NOTE]
> For shifts and rotations, `cout` is always the first bit at the edge of the original value, even if you shift by zero or by several places. On most processors it would be the last bit shifted out.

<a id="compare-an-alu-against-its-gates"></a>

### Compare the ALU with its gates

This program runs four operations on the Ruby ALU and on a version made of individual gates. [Build the gate interpreter](../simulation/gate-level-simulation.md), save this as `alu.rb` and run `bundle exec ruby alu.rb`. The gate simulator returns a bus as [one number for each bit](./gate-level.md#how-values-are-packed), so the program joins the bits before comparing them.

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/sim/gates'

alu = CIRCT::HDL::ALU.new('alu', width: 8)
ops = CIRCT::HDL::ALU
tests = [
  [ops::OP_ADD, 10, 5, 0, 15, 0],
  [ops::OP_SUB, 0, 0, 1, 255, 1],
  [ops::OP_SHL, 0x80, 2, 0, 0, 1],
  [ops::OP_MOD, 37, 0, 0, 0, 1]
]
sim = CIRCT::Sim.gate_level([alu], backend: :interpreter, lanes: 1)
begin
  tests.each do |op, a, b, cin, expected, carry|
    { op: op, a: a, b: b, cin: cin }.each do |pin, value|
      alu.set_input(pin, value)
      sim.poke("alu.#{pin}", [value])
    end
    alu.propagate
    sim.evaluate
    result = sim.peek('alu.result').each_with_index.sum { |bit, i| bit << i }
    raise 'Ruby ALU' unless [alu.get_output(:result), alu.get_output(:cout)] == [expected, carry]
    raise 'gate ALU' unless [result, sim.peek('alu.cout')] == [expected, carry]
  end
ensure
  sim.close
end
```

## Flip-flops and latches

All the flip-flops change on a rising clock edge while `en` is 1, and keep their value while it's 0. Setting `rst` to 1 clears them immediately, even if `en` is 0. `qn` is always the opposite of `q`.

| Component | What happens on an enabled clock edge |
| --- | --- |
| `DFlipFlop`, `DFlipFlopAsync` | Stores `d`. The two behave the same. |
| `TFlipFlop` | Changes to the opposite value if `t` is 1 |
| `JKFlipFlop` | `j` sets it, `k` clears it, both together change it to the opposite value, and neither keeps it |
| `SRFlipFlop` | `s` sets it and `r` clears it. If both are 1, `r` wins. |

If you need a reset that waits for the clock, write [your own register](../installation/first-circuit.md) with `reset_kind: :sync`.

`SRLatch` has no clock. It responds to `s` and `r` for as long as `en` is 1, and `r` wins if both are set. It also has no reset pin, so begin a test by setting `en` and `r`.

## Registers and counters

These also change on a rising clock edge, and reset immediately when `rst` is 1. If several controls are active, the one listed first wins. If none is active, the value stays the same.

| Component | Controls, in order of priority |
| --- | --- |
| `Register` | `en` stores `d` |
| `RegisterLoad` | `load` stores `d` |
| `ShiftRegister` | `load` stores `d`, even if `en` is 0. Then `en` shifts in `d_in`. |
| `Counter` | `load` stores `d`. Then `en` counts up if `up` is 1, or down if it's 0. |
| `ProgramCounter` | `load` stores a new address. Then `en` adds `inc`, where an `inc` of 0 means 1. |
| `StackPointer` | `push` subtracts one. Then `pop` adds one. |

Some details that can surprise you:

- **`ShiftRegister`:** `dir = 0` shifts right and `dir = 1` shifts left, which is the opposite of `BarrelShifter`. `d_out` shows the bit that will leave next, so read it *before* the clock edge.
- **`Counter`:** `tc` marks the last value before the counter wraps, which is 255 when counting up and 0 when counting down. It depends on `up`, so it can change without a clock edge. See the [counter example](../components/sequential-logic.md#counter-rollover-and-load-priority).
- **`ProgramCounter`:** to make it wait, set `en` to 0. Setting `inc` to 0 doesn't work.
- **`StackPointer`:** reset sets it to `initial_rhdl`, which is all ones unless you change it. That value counts as `empty`, and zero counts as `full`. The flags don't stop you from pushing or popping past the limits. It holds only a position, so for a stack that also stores data use [`Stack`](#queue-and-stack-limits).

## RAM, ROM and register files

All of these write on a rising clock edge and read without waiting for one. If you change an address, the output follows immediately.

| Component | What it stores | Extra methods for Ruby tests |
| --- | --- | --- |
| `RAM` | 256 bytes. After a write, the output shows the new value. | `read_mem(addr)`, `write_mem(addr, data)`, `load_program(bytes, start_addr = 0)` |
| `DualPortRAM` | 256 bytes, with two sets of pins on one clock. Avoid concurrent writes to one address in hardware. The Ruby reference keeps a word if all writers agree. If they differ, `peek` raises `CIRCT::Typed::UnknownValue` until the next defined write. | `read_mem`, `write_mem` |
| `ROM` | 256 bytes, set with `contents:`. Outputs zero while it's disabled. | `read_mem`, `write_mem`, `load_contents(bytes, start_addr = 0)` |
| `RegisterFile` | Eight bytes, with two read addresses. Register 0 is an ordinary register that you can write. | `read_reg(addr)`, `write_reg(addr, data)` |

The extra methods access the memory directly, without a clock, and exist only in Ruby. An address or value that is too large wraps around, so check yours. Call `propagate` afterwards to update the outputs. To put data into a compiled ROM, [load it before compiling](../architecture/compilation-pipeline.md#compile-a-rom-with-its-contents).

<a id="fifo-and-stack-boundaries"></a>

## Queue and stack limits

`FIFO` and `Stack` each store 16 bytes. Reset empties them by clearing their positions, although the old bytes stay in memory. Keep the write and push controls at 0 during reset.

**[FIFO](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/memory/fifo.rb)** returns bytes in the order they arrived. `dout` shows the oldest byte, and is valid only while `empty` is 0. `count` says how many bytes are stored.

If you read and write in the same cycle, what happens depends on how full the queue was **before** the clock edge.

| Bytes stored | What happens | Bytes stored afterwards |
| --- | --- | --- |
| 0 | Only the write | 1 |
| 1–15 | Both | The same |
| 16 | Only the read | 15 |

This program tests both limits, and also checks that the queue wraps around correctly.

```ruby
require 'circt/components'

fifo = CIRCT::HDL::FIFO.new('pending')
cycle = lambda do |write, read, byte|
  fifo.set_input(:wr_en, write)
  fifo.set_input(:rd_en, read)
  fifo.set_input(:din, byte)
  [0, 1].each do |level|
    fifo.set_input(:clk, level)
    fifo.propagate
  end
end

fifo.set_input(:rst, 1)
cycle.call(0, 0, 0)
fifo.set_input(:rst, 0)
cycle.call(1, 1, 0x20)
raise 'read accepted on empty' unless fifo.get_output(:count) == 1
(1..15).each { |i| cycle.call(1, 0, 0x20 + i) }
raise 'missing full' unless fifo.get_output(:full) == 1
raise 'head lost' unless fifo.get_output(:dout) == 0x20
cycle.call(1, 1, 0xff)
raise 'write accepted on full' unless fifo.get_output(:count) == 15
raise 'next byte' unless fifo.get_output(:dout) == 0x21
cycle.call(1, 1, 0xee)
raise 'occupancy' unless fifo.get_output(:count) == 15
raise 'wrapped tail' unless fifo.get_output(:wr_ptr) == 1
```

**[Stack](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/memory/stack.rb)** returns the newest byte first. `dout` shows the top byte, or zero if the stack is empty. Read it before you pop, because the next clock edge replaces it. `sp` is the number of bytes stored.

A push on a full stack and a pop on an empty one are ignored. If you request both at once, the push wins, unless the stack is full, in which case the pop does.
