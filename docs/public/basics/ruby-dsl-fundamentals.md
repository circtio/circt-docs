---
title: "The Ruby hardware DSL"
tags:
  - basics
  - ruby
  - dsl
---

The CIRCT domain-specific language (DSL) uses Ruby classes to define components. Parameters determine the circuit structure during elaboration. The testbench drives each instance’s input pins and checks its outputs during simulation.

## Build a masked write

A write mask selects which bits of the current value to replace. Each set bit selects the corresponding input bit. Save this as `merge.rb` and run it from the [workspace](../installation/getting-started.md) with `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib merge.rb`.

```ruby
require 'circt/dsl'

class Merge < CIRCT::Component
  parameter :bits, default: 8
  input :before, width: :bits
  input :incoming, width: :bits
  input :mask, width: :bits
  output :merged, width: :bits

  behavior do
    kept = before & ~mask
    merged <= kept | (incoming & mask)
  end
end

[[8, 0xf0, 0x31, 0x0f, 0xf1],
 [4, 0x06, 0x09, 0x03, 0x05]].each do |bits, old, data, mask, result|
  dut = Merge.new('update', bits: bits)
  dut.set_input(:before, old)
  dut.set_input(:incoming, data)
  dut.set_input(:mask, mask)
  dut.propagate
  raise 'masked update' unless dut.get_output(:merged) == result
end
```

In the first row, the mask preserves the high nibble of `0xf0` and replaces the low nibble with `0x1` from `0x31`. The merged byte is `0xf1`. The second row configures the same class for a four-bit datapath.

## Ports, parameters and expressions

| Construct | Meaning |
| --- | --- |
| `parameter :bits, default: 8` | Set a default width that each instance can override. |
| `input` and `output` | Name the pins. An omitted width means one bit. |
| `wire :pending, width: 4` | Declare a named internal signal available to the block or a connection. |
| `behavior do … end` | Describe combinational expressions. All paths should drive a value. |
| `kept = …` | Give an expression a Ruby name. It has no clock or storage. |
| `merged <= …` | Drive an output with the expression on the right. |
| `set_input`, `propagate`, `get_output` | Drive a specific value, let the circuit settle, read its result. |

Use `local(:name, expr, width: n)` when a named intermediate expression needs an explicit width. Use `lit(number, width: n)` to give a constant its hardware width. Parenthesize expressions when Ruby operator precedence could change their meaning.

## Ruby conditions and hardware multiplexers

A Ruby `if` is useful for a fixed option such as building a debug port. A selector pin can change on every cycle. Use `mux(select, when_high, when_low)` or `case_select` for that decision. In Ruby even the integer zero is truthy. For a signal object, `if enable` selects the same branch at elaboration regardless of the simulated pin value.

The mask above uses four bitwise operations. Toggle the inputs below to isolate what each gate contributes, then follow [carry propagation in the address adder](https://circt.io/blog/full-adder/).

<div data-lab="gates"></div>

For state that survives a clock edge, use a [sequential block](../components/sequential-logic.md). For the exact behavior of slices and compound expressions, see [Signals and types](./signals-and-types.md).

## Parity from a parameterized loop

An XOR reports whether two inputs differ. Chain several XORs and the result records whether an odd number of input bits are high. A Ruby loop can build that chain at elaboration time. Once constructed, every XOR evaluates from its inputs.

Select XOR and try all four pairs. Adding a high bit flips the accumulated parity. Adding a low bit leaves it unchanged.

<div data-lab="gates"></div>

The first reduction combines four signal expressions. The second loop applies sixteen concrete values and compares the result with a Ruby population count.

Set up the [workspace](../installation/getting-started.md). Save `parity.rb` at the workspace root and run `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib parity.rb`.

```ruby
require 'circt/dsl'

def parity(bits)
  Class.new(CIRCT::Component) do
    input :data, width: bits
    output :odd
    behavior do
      terms = bits.times.map { |i| data[i] }
      odd <= terms.reduce { |a, b| a ^ b }
    end
  end
end

dut = parity(4).new('check')
16.times do |value|
  dut.set_input(:data, value)
  dut.propagate
  expected = value.digits(2).sum & 1
  raise "input #{value}" unless dut.get_output(:odd) == expected
end
```

For input 7, three bits are high and `odd` is one. For input 15 there are four high bits, so `odd` is zero. A chained reduction can have a longer dependency path than a balanced tree. Inspect the generated gates before assuming a particular shape.

### Know when a decision happens

| Decision | Use | Effect |
| --- | --- | --- |
| How many inputs? | Ruby parameter or generator | Fixes the datapath width |
| Which operand? | `mux` or `case_select` | Selects a live signal |
| When to remember? | `sequential` | Updates a register on an edge |

Continue with [signals and types](signals-and-types.md) or build [a reusable handshake interface](ports-and-interfaces.md).

**Reference** · [Ruby DSL](../reference/ruby-dsl.md)
