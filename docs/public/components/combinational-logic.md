---
title: "Combinational logic"
tags:
  - components
  - logic
  - ruby
---

A combinational circuit has no memory. Its outputs depend only on its current inputs, so to test one you set the inputs, call `propagate` once and read the outputs. This guide covers four common kinds: an adder, an operation selector, an arithmetic unit and a priority encoder.

You can [run every example](../installation/getting-started.md#run-the-examples) here with plain Ruby.

<a id="full-adder-carry-generation-and-propagation"></a>

## Add three bits

A full adder adds two bits and a carry from the column to its right. It passes a carry on to the next column in either of two cases:

- Both operands are 1, so this column **generates** a carry of its own.
- Exactly one operand is 1, so this column **propagates** any carry that arrives.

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
results = CIRCT::Test.check(AddBit.new('one'), vectors)
puts "#{results.size} cases passed"
```

```text
8 cases passed
```

You can see both cases in the simulator. Set both operands to 1 and switch the carry input: the carry output stays high, because it was generated. Now clear one operand and switch the carry input again: this time the carry output follows it.

<div data-lab="adder"><a hidden href="https://circt.io/embed/v1/index.html?demo=adder&view=inspect">Open this circuit on circt.io</a></div>

## Select an operation

A `mux` chooses between two values. For more than two, use `case_select`, and always give it a default. This circuit has a two-bit `op` input that selects AND, OR or XOR. The value 3 is unused, so the default returns zero for it.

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
results = CIRCT::Test.check(LogicUnit.new('logic'), vectors)
%w[AND OR XOR unused].zip(results) { |name, row| puts format('%-6s 0x%02X', name, row[:y]) }
```

```text
AND    0x03
OR     0x3F
XOR    0x3C
unused 0x00
```

<a id="read-the-arithmetic-flags"></a><a id="check-alu-flags-against-integer-arithmetic"></a><a id="four-boundary-cases"></a>

## Read the carry and overflow flags

The [library ALU](https://github.com/circtio/circt-rb/blob/main/gems/circt-components/lib/rhdl/hdl/arithmetic/alu.rb) (arithmetic logic unit) combines 16 operations in one component. It takes two eight-bit values `a` and `b`, a carry input `cin` and a four-bit `op`. Besides `result`, it returns four flags: `cout`, `zero`, `negative` and `overflow`.

Two of those flags are easy to confuse, because each one says that the answer didn't fit, but for a different way of reading the numbers.

- `cout` matters for **unsigned** values. It is set when the sum is more than 255.
- `overflow` matters for **signed** values. It is set when the sum is above 127 or below −128.

Try it here. Select ADD with a carry input of zero, then add 1 to 127 and afterwards 1 to 255. The first sets only `overflow`, and the second sets only `cout`.

<div data-lab="alu"><a hidden href="https://circt.io/embed/v1/index.html?demo=alu&view=inspect">Open this circuit on circt.io</a></div>

This program checks four additions that cover every combination of the two flags. It works out each expected flag with ordinary Ruby arithmetic. Save it as `flags.rb` and run `ruby flags.rb`.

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
results = CIRCT::Test.check(CIRCT::HDL::ALU.new('alu'), vectors)
pairs.zip(results) do |(a, b), row|
  puts format('%02X + %02X = %02X  carry %d  overflow %d', a, b, *row.values_at(:result, :cout, :overflow))
end
```

```text
03 + 05 = 08  carry 0  overflow 0
7F + 01 = 80  carry 0  overflow 1
FF + 01 = 00  carry 1  overflow 0
80 + 80 = 00  carry 1  overflow 1
```

In the last row both flags are set. Read as signed numbers, the inputs are both −128, and their sum is too low for eight bits. Read as unsigned numbers they are both 128, and their sum of 256 is too high.

Refer to operations by constants such as `OP_ADD` instead of writing the numbers yourself.

| Opcode | Operations, in increasing order |
| --- | --- |
| 0–3 | `ADD`, `SUB`, `AND`, `OR` |
| 4–7 | `XOR`, `NOT`, `SHL`, `SHR` |
| 8–11 | `SAR`, `ROL`, `ROR`, `MUL` |
| 12–15 | `DIV`, `MOD`, `INC`, `DEC` |

The ALU's result is always as wide as its inputs. If you need the full 16-bit product of two bytes, use `Multiplier`. If you need a quotient and remainder together, or a signal that reports division by zero, use `Divider`.

<a id="priority-encoding-and-the-valid-bit"></a><a id="read-the-priority-rule"></a>

## Choose the highest-priority request

Suppose four devices can each ask for attention at any time, and you can serve only one. A **priority encoder** picks the request with the highest number and outputs its position as a two-bit number.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Request bits</span><small>Four independent inputs</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Encoder4to2</span><small>Highest set bit wins</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Selection</span><small>Two-bit index and valid flag</small></div>
  </div>
</figure>

Two bits can only count from 0 to 3, so the position alone can't say "nobody asked". The encoder therefore has a separate `valid` output. Save this as `priority.rb` and run `ruby priority.rb` to check all 16 request patterns.

```ruby
require 'circt/components'
require 'circt/test'

encoder = CIRCT::HDL::Encoder4to2.new('requests')
cases = 16.times.map do |mask|
  { inputs: { a: mask },
    outputs: { valid: mask.zero? ? 0 : 1, y: [mask.bit_length - 1, 0].max } }
end
results = CIRCT::Test.check(encoder, cases)
[0, 1, 6, 9].each do |mask|
  puts format('%04b -> index %d, valid %d', mask, *results[mask].values_at(:y, :valid))
end
```

```text
0000 -> index 0, valid 0
0001 -> index 0, valid 1
0110 -> index 2, valid 1
1001 -> index 3, valid 1
```

The first two rows have the same index, and only `valid` tells them apart. In the last two rows several requests are active and the highest one wins.

Because the encoder has no memory, a device that keeps its request high can block the lower ones forever. To take turns, remember who was served last using [a register](./sequential-logic.md).

To see an ALU at work in a processor, follow a result into memory in the [CPU8 series](https://circt.io/blog/series/cpu8/).

**Reference** · [Component behavior](../reference/components.md)
