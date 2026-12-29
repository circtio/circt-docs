---
title: "Combinational logic"
tags:
  - components
  - logic
  - ruby
---

A combinational block computes its outputs from the current inputs. Set the inputs, propagate once and read the settled outputs. In a full adder, the operands can generate a carry or propagate an incoming carry.

## Full-adder carry generation and propagation

**Generate** is high when both operands are one. **Propagate** is high when exactly one operand is one. A carry enters the next column if this column generates one, or if it propagates a carry from the previous column.

```ruby
require 'circt/dsl'
require 'circt/test'

class AddBit < CIRCT::Component
  input :a
  input :b
  input :cin
  output :sum
  output :cout

  behavior do
    pass = a ^ b
    generate = a & b
    sum <= pass ^ cin
    cout <= generate | (pass & cin)
  end
end

vectors = [0, 1].repeated_permutation(3).map do |a, b, cin|
  total = a + b + cin
  { inputs: { a: a, b: b, cin: cin },
    outputs: { sum: total & 1, cout: total >> 1 } }
end
CIRCT::Test.check(AddBit.new('one'), vectors)
```

In the lab, set both operands to one and toggle carry-in. Carry-out stays high. Now clear one operand and repeat. Carry-out follows carry-in. The lab exposes intermediate probes that the library's `FullAdder` keeps internal.

<div data-lab="adder"></div>

## Select an operation

A mux selects between two expressions. For several operations, use `case_select` with a complete default. This two-bit instruction field reserves value 3. Its default returns zero so a previous result can never leak into the next operation.

```ruby
require 'circt/dsl'
require 'circt/test'

class LogicUnit < CIRCT::Component
  input :a, width: 8
  input :b, width: 8
  input :op, width: 2
  output :y, width: 8

  behavior do
    y <= case_select(op, { 0 => a & b, 1 => a | b, 2 => a ^ b },
                     default: lit(0, width: 8))
  end
end

vectors = [0x03, 0x3f, 0x3c, 0].each_with_index.map do |expected, op|
  { inputs: { a: 0x0f, b: 0x33, op: op }, outputs: { y: expected } }
end
CIRCT::Test.check(LogicUnit.new('logic'), vectors)
```

## Read the arithmetic flags

The [library ALU](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/arithmetic/alu.rb) defaults to eight-bit inputs `a` and `b`, one-bit `cin` and a four-bit `op`. It returns `result`, `cout`, `zero`, `negative` and `overflow`. Choose the named `OP_` constants instead of hard-coding instruction numbers.

| Opcode | Operations in increasing order |
| --- | --- |
| 0–3 | `ADD`, `SUB`, `AND`, `OR` |
| 4–7 | `XOR`, `NOT`, `SHL`, `SHR` |
| 8–11 | `SAR`, `ROL`, `ROR`, `MUL` |
| 12–15 | `DIV`, `MOD`, `INC`, `DEC` |

```ruby
require 'circt/components'
require 'circt/test'

alu = CIRCT::HDL::ALU.new('alu')
add = { op: CIRCT::HDL::ALU::OP_ADD, cin: 0, b: 1 }
p CIRCT::Test.check(alu, [
  { inputs: add.merge(a: 127), outputs: { result: 128, cout: 0, overflow: 1 } },
  { inputs: add.merge(a: 255), outputs: { result: 0, cout: 1, overflow: 0 } }
])
```

The first addition exceeds the signed limit of 127 and sets `overflow`. The second exceeds the unsigned limit of 255 and sets `cout`. Compare the two flags in **Trace**.

<div data-lab="alu"></div>

For a wider product use `Multiplier`, whose two eight-bit inputs produce a 16-bit output. Use `Divider` when the design needs both quotient and remainder plus an explicit `div_by_zero` response. See [Signals and widths](../basics/signals-and-types.md) before combining a result with a differently sized bus.

## Priority encoding and the valid bit

Four peripherals can assert four independent request lines. A two-bit selector can identify the winner. If the lines are all low, every selector value still identifies a peripheral. Carry a separate valid bit so the receiver can tell when to ignore the result.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Request bits</span><small>Four independent inputs</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Encoder4to2</span><small>Highest set bit wins</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Selection</span><small>Two-bit index and valid flag</small></div>
  </div>
</figure>

The Ruby reference uses integer bit length to compute the highest asserted index, independently of the hardware implementation.

Set up the [workspace](../installation/getting-started.md). Save `priority.rb` at the workspace root and run `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib priority.rb`.

```ruby
require 'circt/components'
require 'circt/test'

encoder = CIRCT::HDL::Encoder4to2.new('requests')
cases = 16.times.map do |mask|
  { inputs: { a: mask },
    outputs: { valid: mask.zero? ? 0 : 1, y: [mask.bit_length - 1, 0].max } }
end
results = CIRCT::Test.check(encoder, cases)
p results.values_at(0, 1, 6, 9)
```

Masks 0 and 1 produce the same encoded index. Only `valid` distinguishes the two. For multiple asserted bits, the highest numbered request wins.

### Read the priority rule

| Mask | Selected index | Valid | Reason |
| --- | --- | --- | --- |
| 0000 | 0 | 0 | No request |
| 0001 | 0 | 1 | Only request zero |
| 0110 | 2 | 1 | Request two outranks one |
| 1001 | 3 | 1 | Request three outranks zero |

The priority decision has no memory. A permanently asserted high-priority input can starve another source. To rotate priority after a grant, add [sequential state](sequential-logic.md).

## Check ALU flags against integer arithmetic

The same addition can change the carry flag, the overflow flag or neither. Comparing four input pairs makes the distinction visible.

Select ADD and set carry-in to zero. Add one to 127. Then add one to 255. A byte can represent unsigned values up to 255, but the largest positive signed byte is 127. Both additions cross a boundary.

Check the high bit of the result alongside `overflow` and `cout`. The high bit alone tells you how to interpret the stored byte as a signed value.

<div data-lab="alu"></div>

Convert each operand to a signed integer before adding it. Independently compute the unsigned total. The circuit receives the same bit patterns for both interpretations.

Set up the [workspace](../installation/getting-started.md). Save `flags.rb` at the workspace root and run `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib flags.rb`.

```ruby
require 'circt/components'
require 'circt/test'

signed = ->(byte) { byte < 128 ? byte : byte - 256 }
pairs = [[3, 5], [127, 1], [255, 1], [128, 128]]
vectors = pairs.map do |a, b|
  total = a + b
  mathematical = signed.call(a) + signed.call(b)
  { inputs: { a: a, b: b, cin: 0, op: CIRCT::HDL::ALU::OP_ADD },
    outputs: { result: total & 255, cout: total >> 8,
               overflow: mathematical.between?(-128, 127) ? 0 : 1 } }
end
p CIRCT::Test.check(CIRCT::HDL::ALU.new('alu'), vectors)
```

The last case adds two signed values of −128. Their sum falls below the range of an eight-bit signed integer. The unsigned result also needs nine bits, so both flags are set.

### Four boundary cases

| Input bytes | Result byte | Carry | Overflow |
| --- | --- | --- | --- |
| 03 + 05 | 08 | 0 | 0 |
| 7F + 01 | 80 | 0 | 1 |
| FF + 01 | 00 | 1 | 0 |
| 80 + 80 | 00 | 1 | 1 |

The operands and results above are hexadecimal. Continue with the [CPU8 series](https://circt.io/blog/series/cpu8/) to follow a result from the ALU into the accumulator and memory.

**Reference** · [Component behavior](../reference/components.md)
