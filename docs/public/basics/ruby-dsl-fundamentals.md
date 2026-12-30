---
title: "Ruby DSL basics"
tags:
  - basics
  - ruby
  - dsl
---

You describe a circuit by writing a Ruby class. The class lists the circuit's pins and says how its outputs depend on its inputs. The set of methods you use to do this is the toolkit's hardware language, or DSL (domain-specific language).

## Build a masked write

This circuit replaces only some bits of a value. The `mask` input marks the bits to replace: where a mask bit is 1, the result takes the new bit, and everywhere else it keeps the old one.

Save this as `merge.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby merge.rb`.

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
  actual = dut.get_output(:merged)
  raise 'masked update' unless actual == result
  puts format('%d bits: 0x%X', bits, actual)
end
```

```text
8 bits: 0xF1
4 bits: 0x5
```

In the first case the mask is `0x0f`, so the upper four bits of `0xf0` stay and the lower four are replaced by the `1` from `0x31`. The second case uses the same class at a different size, because `bits` is a parameter that each instance can set.

The variable name `dut` in these examples stands for "device under test", the usual name for the circuit being checked.

## Ports, parameters and expressions

| Construct | Meaning |
| --- | --- |
| `parameter :bits, default: 8` | Set a default width that each instance can override. |
| `input` and `output` | Name the pins. A pin with no width is one bit. |
| `wire :pending, width: 4` | Declare a named internal signal for the block or a connection to use. |
| `behavior do … end` | Describe combinational logic, whose outputs depend only on the current inputs. Give every output a value on all paths. |
| `kept = …` | Give an expression a Ruby name. This adds no clock or storage. |
| `merged <= …` | Drive an output with the expression on the right. |
| `set_input`, `propagate`, `get_output` | Set a pin, let the circuit settle and read a result. |

Two helpers set widths explicitly. Use `lit(number, width: n)` for a constant and `local(:name, expr, width: n)` for a named intermediate value. Ruby's operator precedence still applies to hardware expressions, so add parentheses whenever the order could be unclear.

<a id="ruby-conditions-and-hardware-multiplexers"></a>

## When to use `if` and when to use `mux`

A Ruby `if` runs once, while the circuit is being built. Use it for choices that never change afterwards, such as whether to include a debug port. To choose between two values while the circuit is running, use `mux(select, when_high, when_low)`, or `case_select` when there are more than two.

> [!WARNING]
> Don't write `if enable` when `enable` is an input pin. In Ruby, a signal object is always true, so the circuit would be built with the first branch and would ignore the pin.

| What you are deciding | Use | Effect |
| --- | --- | --- |
| How many inputs the circuit has | A Ruby parameter or loop | Fixes the size of the circuit |
| Which value to pass on right now | `mux` or `case_select` | Selects a live signal |
| When to remember a value | `sequential` | Updates a register on a clock edge |

<a id="parity-from-a-parameterized-loop"></a><a id="know-when-a-decision-happens"></a>

## Build logic with a Ruby loop

Because a component is Ruby code, a loop can create as much logic as you need. This example computes **parity**, which tells you whether an odd number of input bits are 1. XOR does this for two bits, so chaining XORs extends it to any number.

You can see the rule in the simulator. Select XOR and try all four input pairs. Changing one input from 0 to 1 always flips the result.

<div data-lab="gates"><a hidden href="https://circt.io/embed/v1/index.html?demo=gates&view=inspect">Open this circuit on circt.io</a></div>

Save this as `bit_parity.rb` and run `ruby bit_parity.rb`.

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
puts '16 values passed'
```

```text
16 values passed
```

Inside `behavior`, `reduce` joins the four input bits with XOR gates. That happens once, while the circuit is being built. The loop at the end of the file is the test, and it tries all 16 input values against a count done in plain Ruby. For the input 7, three bits are 1, so `odd` is 1. For 15, all four bits are 1, so `odd` is 0.

A chain of gates is slower in real hardware than a balanced tree of the same gates. If speed matters, [inspect the generated gates](../synthesis/gate-synthesis.md) to see which shape you got.

Next, read [Signals, widths and signed values](./signals-and-types.md). To store a value between clock edges, see [Registers, counters and clock edges](../components/sequential-logic.md).

**Reference** · [Ruby DSL reference](../reference/ruby-dsl.md)
