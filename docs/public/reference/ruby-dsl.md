---
title: "Ruby DSL reference"
tags:
  - reference
  - ruby
  - dsl
---

This page describes every part of the Ruby hardware language. If you are learning it, start with [Ruby DSL basics](../basics/ruby-dsl-fundamentals.md) and come back here for the details.

Load the language with `require 'circt/dsl'`. A **class** describes a circuit. An **object** made from that class has fixed parameters, and holds the current values of its signals. You can test the object directly, or [compile](./compiler.md) the class and test the result in a [simulation session](./simulation.md).

| Task | Reference |
| --- | --- |
| Define a component's pins | [Ports and wires](#ports-and-internal-wires), [parameters](#parameters) |
| Describe logic | [Behavior](#combinational-behavior), [operators](#operators-and-widths), [selection](#choose-between-values) |
| Store values | [Clocked blocks](#clocked-behavior), [memory](#memory-ports), [state machines](#state-machines) |
| Combine components | [Instances](#instances-and-connections), [vectors](#vectors), [bundles](#bundles) |
| Compile and test | [Compile and export](#compilation-and-export), [compare engines](#compare-ruby-with-the-compiled-design) |

[Run the examples](../installation/getting-started.md#run-the-examples) explains how to run the code on this page. If an example starts with a comment such as `# add_word.rb`, save it under that name, because a later example loads it.

## Ports and internal wires

This component adds two words and a carry. Two four-bit numbers and a carry add up to 31 at most, which needs five bits, so the full answer goes into a wire that is one bit wider than the inputs.

```ruby
# add_word.rb
require 'circt/dsl'
require 'circt/test'

class AddWord < CIRCT::Component
  parameter :bits, default: 8
  parameter :extended, default: -> { @bits + 1 }
  input :a, width: :bits
  input :b, width: :bits
  input :cin, default: 0
  wire :total, width: :extended
  output :sum, width: :bits
  output :carry
  output :parity

  behavior do
    n = port_width(:sum)
    total <= a + b + cin
    sum <= total[(n - 1)..0]
    carry <= total[n]
    parity <= reduce_xor(total[(n - 1)..0])
  end
end

def check_add(dut)
  CIRCT::Test.check(dut, [
    { inputs: { a: 15, b: 1, cin: 1 }, outputs: { sum: 1, carry: 1, parity: 1 } },
    { inputs: { a: 3, b: 2, cin: 0 }, outputs: { sum: 5, carry: 0, parity: 0 } }
  ])
end

part = AddWord.new('add', bits: 4)
raise 'binding' unless part.parameter_values == { bits: 4, extended: 5 }
check_add(part)
```

Inside the hardware block, each port is available as a method with the same name. Give pins, wires and Ruby variables different names. If you write `sum = …` in this block, for example, the Ruby variable hides the output `sum`.

| Class declaration | Meaning |
| --- | --- |
| `input :a, width: :bits` | A readable pin driven by the caller. Width is a positive integer or a parameter symbol. |
| `input :cin, default: 0` | A one-bit pin with a default recorded for the compiler. In Ruby, inputs always start at zero whatever the default is, so set them explicitly in tests. |
| `output :sum, width: :bits` | A pin driven by this component, or by a component inside it. You can also read it. |
| `wire :total, width: :extended` | An internal signal with no pin. Use it to connect parts of the circuit, to watch a value or to hold state. |

Declare one name in each call. A signal with no `width:` is one bit wide. An input's `default:` can also be a lambda that calculates the value. With no arguments, it reads the parameters from instance variables such as `@bits`. With one argument it receives the width, and with two it receives the width and all the parameters. The [ports module](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/ports.rb) records the declarations in order. In a test, you can get the actual [wire objects](./simulation.md#ruby-signals-and-wires) with `part.inputs.fetch(:a)`, `part.outputs.fetch(:sum)` and `part.internal_signals.fetch(:total)`.

## Optional types

Use `type:` on individual inputs, outputs and wires. For example,
`input :b, width: :bits` and `input :b, type: uint(:bits)` both produce
an unsigned pin with a width determined by `bits`. Use
`input :delta, width: 8, type: :sint` or `input :delta, type: sint(8)`
for a signed input. A conflicting width is an error at that declaration.

| Hardware | Declaration |
| --- | --- |
| One-bit flag | `input :valid` or `input :valid, type: bool` |
| Four eight-bit elements | `input :lanes, type: vec(4, uint(8))` |
| Request with named fields | `input :request, type: bundle(valid: bool, data: uint(8))` |
| Signal whose width is inferred from its driver | `wire :word, type: uint` |
| Signed output | `output :result, type: sint(9)` |

Types apply to the hardware values in the block. Signed values use signed
comparisons and arithmetic right shifts. Cast explicitly with `as_uint`
or `as_sint` when combining signed and unsigned operands.

Use `definition = AddWord.elaborate(bits: 4)` to build hardware once.
`AddWord.from_definition(definition)` starts an independent Ruby simulation.
`definition.compile` sends that same graph to the compiler. Neither operation
reruns the generator. To change parameters, elaborate a new definition.

<a id="parameter-binding"></a>

## Parameters

A parameter such as `parameter :bits, default: 8` is a setting that you choose when you create or compile a component. Afterwards it can't change.

| To set it for | Write |
| --- | --- |
| One object | `AddWord.new('add', bits: 4)` |
| A compiled design | `CIRCT.compile(AddWord, frontend: :ruby, top: 'Nibble', parameters: { bits: 4 })` |

When you create an object, this happens in order:

1. Ordinary defaults and the values you passed are set.
2. Defaults written as lambdas are calculated, in the order they were declared. In `AddWord`, `@bits` is already 4 when the lambda calculates `@extended`. If you pass `extended:` yourself, the lambda is skipped.
3. The widths of ports and wires are worked out, and the components inside this one are created.

Inside a hardware block, read a parameter with `param(:bits)`. Instance variables such as `@bits` work only in the default lambdas. To get a port's width, use `port_width(:sum)` or `sum.width` in a `behavior` block, and `sum.width` in a clocked block.

`part.parameter_values` returns every value, including the calculated ones.

> [!WARNING]
> A misspelled parameter can be ignored without an error, which leaves you with the default size. If a width matters, check `parameter_values` or the width of the actual wires.

You can also inspect a class without creating an object, using `_ports(settings)` and `_signals(settings)`. Pass all the parameters, for example `part.parameter_values`. If you pass only some, calculated widths can be based on the defaults. For the library's own parameters, see the [library parameter list](./components.md#parameters-and-fixed-widths).

## Combinational behavior

A `behavior` block describes combinational logic. During [elaboration](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/circt/typed/definition.rb), the blocks on a component run in declaration order and record hardware operations. The [Ruby interpreter](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-ruby/lib/circt/typed/simulation.rb) and compiler both use those operations.

- **Assigning:** `sum <= expr` drives an output or wire. `part_sum = expr` only gives the expression a Ruby name, and creates no hardware of its own.
- **Constants:** `lit(value, width: n)` is a number with a fixed width. Always give the width for zero, −1 and masks. A plain `0` inside `cat` takes up only one bit, so write `lit(0, width: 8)` for a zero byte.
- **Intermediate values:** `local(:difference, a - b, width: 8)` names a value and sets its width. Give the width whenever you are about to slice, join or compare the value. Without it, the value keeps the full width of the expression.
- **Comparisons:** put parentheses around a comparison when you assign it, as in `out <= (a < b)`. For "less than or equal" use `a.ule(b)`, because `<=` can also mean assignment.
- **Ruby control flow:** `if` and loops work on parameters and constants, while the circuit is being built. To decide something from a signal, use `mux`.

> [!WARNING]
> Give every output a value in every case. If you leave one out, the Ruby version can keep the value from last time, which real combinational logic can't do. If you do want to remember a value, use a register.

If a block assigns a signal and then reads it, the read can see the new value. Only the last assignment reaches the outside.

## Operators and widths

A component family can choose wrapping addition by defining
`def self.add(lhs, rhs) = lhs.add_wrap(rhs)` on its base class. The hook
receives hardware operands and returns a value from this definition.
Call `add_full` or `add_wrap` inside it. Calling `lhs + rhs` there would
re-enter the hook and raises an error. Adding ordinary Ruby parameters
still uses Ruby integer arithmetic.

In this table, `a` is `m` bits wide, `b` is `n` bits wide and `w` is the larger of the two. The second column is the width of the result before you assign it. If the destination is narrower, it keeps the low bits. The [source code](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/circt/typed/value.rb) defines these rules.

| Expression | Bits | Operation |
| --- | --- | --- |
| `a & b`, `a \| b`, `a ^ b` | `w` | Bitwise AND, OR, XOR |
| `~a` | `m` | Invert within the operand width |
| `a + b` | `w + 1` by default | Each addition keeps its carry unless the component overrides `self.add`. |
| `a.add_full(b)` | `w + 1` | Keep the carry regardless of the component policy. |
| `a.add_wrap(b)` | `w` | Drop the carry regardless of the component policy. |
| `a - b` | `w` | Subtract. Detect unsigned borrow separately with `a < b`. |
| `a * b` | `m + n` | Full product |
| `a / b`, `a % b` | `m` | Unsigned quotient and remainder |
| `a << b`, `a >> b` | `m` | Shift left or right. Right shifts sign-extend a signed operand. Widen the operand first to retain more high bits. |
| `a == b`, `a != b` | 1 | Equality and inequality |
| `a < b`, `a > b`, `a.ule(b)`, `a.uge(b)` | 1 | Ordering follows the operand types. Use `ule` and `uge` to compare unsigned values explicitly. |
| `a.slt(b)`, `a.sle(b)`, `a.sgt(b)`, `a.sge(b)` | 1 | Signed two's-complement ordering |
| `a.shrs(b)` | `m` | Arithmetic right shift using an unsigned amount |
| `a.divs(b)`, `a.mods(b)` | `m` | Signed quotient truncated toward zero and remainder with the dividend's sign |
| `reduce_and(a)`, `reduce_or(a)`, `reduce_xor(a)` | 1 | All ones, any one, odd number of ones |

Three things to remember:

- For signed operations, make both operands the same width.
- `shrs` and `divs` can give different answers when you [halve a negative number](../basics/signals-and-types.md#shift-or-divide-a-negative-number).
- Dividing by zero gives zero, with no error. If your design needs to report it, add a signal for it, as the [library ALU](./components.md#alu-operations-and-flags) does.

<a id="underflow-and-widening"></a>

### Subtract without losing the borrow

A subtraction wraps around at the width of its operands, not at the width of the output. In eight bits, `0 - 1` gives `0xff`, and storing that in a 16-bit output gives `0x00ff` and not `0xffff`. If you need to know that a borrow happened, compare the operands.

```ruby
require 'circt/dsl'
require 'circt/test'

class Delta < CIRCT::Component
  input :a, width: 8
  input :b, width: 8
  output :word, width: 16
  output :large
  output :borrow

  behavior do
    result = local(:difference, a - b, width: 8)
    word <= cat(lit(0, width: 8), result)
    large <= (result > lit(100, width: 8))
    borrow <= (a < b)
  end
end

def check_delta(dut)
  CIRCT::Test.check(dut, [
    { inputs: { a: 0, b: 1 }, outputs: { word: 255, large: 1, borrow: 1 } }
  ])
end
check_delta(Delta.new('delta'))
```

<a id="slices-concatenation-and-replication"></a>

### Select, join and repeat bits

Bit 0 is the least significant.

| Expression | Result |
| --- | --- |
| `a[7..4]` | Bits 7 to 4. Two dots include both ends. |
| `a[7...4]` or `a[5...8]` | Bits 7 to 5. Three dots leave out the second end, whichever way round you write it. |
| `a[3...3]` | An empty range, which raises `ArgumentError` |
| `a[position]` | One bit, chosen by a signal while the circuit runs. Keep `position` in range. |
| `cat(high, low)` or `high.concat(low)` | Both joined together, with the first one in the higher position |
| `a.replicate(k)` | `a` repeated `k` times |

To extend a signed byte to 16 bits, repeat bit 7 eight times and join the byte after it: `byte[7].replicate(8).concat(byte)`.

<a id="multiplexers-and-decode-tables"></a>

## Choose between values

In a `behavior` block, `mux(test, high, low)` gives `high` when the one-bit `test` is 1, and `low` otherwise. `if_else` does the same thing. Both the Ruby interpreter and compiled hardware use the wider arm for the result width. For example, `cat(flag, mux(test, 1, byte))` puts `flag` at bit 8 whenever `byte` is eight bits wide, even when the selector picks `1`.

A plain negative integer uses the result width. With an eight-bit `byte`, `mux(test, -1, byte)` produces `0xff` when selected. To specify a four-bit pattern, use `mux(test, lit(-1, width: 4), byte)`. Selecting that literal produces `0x0f`.

`case_select(selector, choices, default: 0)` chooses from a list. Each key is a number or a group such as `[0, 2]`. The first match wins, and the default covers everything else. The result is as wide as the widest choice. The selector is unsigned, and a key that doesn't fit in it can never match.

This decoder extends a byte to 16 bits in one of three ways, and returns zero for the unused fourth code. Separately, it reads one bit of the byte.

```ruby
require 'circt/dsl'
require 'circt/test'

class Operand < CIRCT::Component
  input :byte, width: 8
  input :kind, width: 2
  input :position, width: 3
  output :word, width: 16
  output :flag

  behavior do
    sign_fill = byte[7].replicate(8)
    zero = lit(0, width: 8)
    doubled = local(:doubled, cat(zero, byte) << 1, width: 16)
    word <= case_select(kind, {
      0 => cat(zero, byte),
      1 => sign_fill.concat(byte),
      2 => doubled
    }, default: lit(0, width: 16))
    flag <= byte[position]
  end
end

def check_operand(dut)
  rows = [0x0081, 0xff81, 0x0102, 0].each_with_index.map do |value, i|
    { inputs: { byte: 0x81, kind: i, position: i },
      outputs: { word: value, flag: i.zero? ? 1 : 0 } }
  end
  CIRCT::Test.check(dut, rows)
end

check_operand(Operand.new('operand'))
```

`case_expr(selector, choices, default: 0, width: n)` works the same way but lets you set the width of the result. Clocked blocks have a similar method called [`case_of`](#choose-between-values-in-a-clocked-block).

## Clocked behavior

A `sequential` block describes registers, which change on a clock edge. To use one, inherit from `CIRCT::SequentialComponent` and include [`CIRCT::DSL::Sequential`](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/sequential.rb).

If the class needs other modules too, the order matters. Include `CIRCT::DSL::Memory` first, then `CIRCT::DSL::Behavior`, then `CIRCT::DSL::Sequential`.

| `sequential` keyword | Meaning |
| --- | --- |
| `clock:` | The clock signal. Registers update when it goes from low to high. Required. |
| `reset:` | The reset signal. Leave it out if there is none. |
| `reset_kind:` | `:async` (the default) resets immediately. `:sync` waits for a rising edge. |
| `reset_active_low:` | `true` if 0 means reset. If you leave it out, a name such as `rstn` or `resetn`, or one ending in `_n`, `_l`, `_rstn` or `_resetn`, is assumed to be active low. |
| `reset_values:` | The value each register takes on reset, as a number or the name of a parameter. List every register that has to reset. |
| `initial_values:` | The values at power-on, if they differ from the reset values. Not every target supports this, so check yours. |

All registers read their inputs just before the edge and change together, so every expression in the block sees the old values. Logic that depends on the registers settles again afterwards.

When you test a component in Ruby, call `propagate` once with the clock low and once with it high. If the clock stays high, there is no new edge and nothing changes.

<a id="clocked-cases-and-priority"></a>

### Choose between values in a clocked block

Clocked blocks have two methods of their own.

- Clocked `mux` and `if_else` retain the true arm's width. For an eight-bit `byte`, write `cat(flag, mux(test, lit(1, width: 8), byte))` to put `flag` at bit 8. A plain `1` would put it at bit 1.
- In a clocked assignment, `q <= -1` retains the one-bit literal and sets an eight-bit register to `0x01`. Use `q <= lit(-1, width: 8)` for an eight-bit mask of ones.
- Clocked `case_select` and `case_of` use the width of the first choice, or eight bits if that is a plain number. With `case_of(selector, choices)`, put the default inside the list as `default:`.
- `if_chain(width: n)` tests conditions in order. Add `when_cond(condition, value)` for each and end with `else_val(value)`. If you leave out `else_val`, the result is zero, so write `else_val(q)` to keep a register's value.

This example is the address register of a small processor. A jump (`redirect`) has priority over waiting (`stall`), and `format` says how many bytes to move forward. `previous` always holds the address from before the last edge.

```ruby
# address.rb
require 'circt/dsl'
require 'circt/test'

class Address < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential
  parameter :start_pc, default: 0x20
  input :clk
  input :rst_n
  input :redirect
  input :stall
  input :target, width: 8
  input :format, width: 2
  output :pc, width: 8
  output :previous, width: 8

  sequential clock: :clk, reset: :rst_n, reset_kind: :sync,
             reset_active_low: true, reset_values: { pc: :start_pc, previous: 0 } do
    size = case_of(format, { [0, 1] => 1, 2 => 2, default: 4 })
    next_pc = local(:next_pc, pc + size, width: 8)
    pc <= if_chain(width: 8)
      .when_cond(redirect, target)
      .when_cond(stall, pc)
      .else_val(next_pc)
    previous <= pc
  end
end

def check_address(dut)
  rows = [
    [{ rst_n: 0 }, 0x20, 0],
    [{ rst_n: 1, format: 2 }, 0x22, 0x20],
    [{ redirect: 1, stall: 1, target: 0xfe }, 0xfe, 0x22],
    [{ redirect: 0 }, 0xfe, 0xfe],
    [{ stall: 0, format: 3 }, 0x02, 0xfe]
  ]
  vectors = rows.flat_map do |pins, address, prior|
    [{ inputs: pins.merge(clk: 0), outputs: {} },
     { inputs: pins.merge(clk: 1), commit: true,
       outputs: { pc: address, previous: prior } }]
  end
  CIRCT::Test.check(dut, vectors)
end

check_address(Address.new('fetch'))
```

The inputs [keep their values](../basics/testing-with-rspec.md#write-vectors-for-clocked-circuits) from one row to the next. `stall` is therefore still high in the fourth row, and the address waits at `0xfe` before moving on to `0x02`.

To set up a test, you can read and write a register directly with `read_reg(:pc)` and `write_reg(:pc, value)`. These work only in Ruby. If you want to run the same test on a compiled design, use the component's own reset and load inputs. For the rules of the library's registers, see [flip-flops](./components.md#flip-flops-and-latches) and [registers and counters](./components.md#registers-and-counters).

### Multiple clocks

A component can have several `sequential` blocks, with the same clock or different ones. Assign each register in only one of them. If two clocks rise at the same moment, set both inputs before calling `propagate`.

In this example, one clock writes a value and the other reads it. In the last step both rise together, so the reader still sees the old value.

```ruby
# mailbox.rb
require 'circt/dsl'
require 'circt/test'

class Mailbox < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential
  input :send_clk
  input :receive_clk
  input :data, width: 8
  output :pending, width: 8
  output :sample, width: 8

  sequential(clock: :send_clk) { pending <= data }
  sequential(clock: :receive_clk) { sample <= pending }
end

def check_mailbox(dut)
  CIRCT::Test.check(dut, [
    { inputs: { send_clk: 0, receive_clk: 0, data: 12 }, outputs: {} },
    { inputs: { send_clk: 1 }, commit: true, outputs: { pending: 12 } },
    { inputs: { send_clk: 0, data: 45 }, outputs: {} },
    { inputs: { send_clk: 1, receive_clk: 1 }, commit: true,
      outputs: { pending: 45, sample: 12 } }
  ])
end

check_mailbox(Mailbox.new('mailbox'))
```

In a compiled session, `step(:send_clk, :receive_clk)` raises both clocks together. With two separate `step` calls, the reader would see the new value.

> [!NOTE]
> This example shows only how the simulation orders events. In real hardware, passing data between unrelated clocks needs a special circuit, called a clock domain crossing, to be reliable.

## Instances and connections

[`instance(name, component_class, **parameters)`](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/structure.rb) places a component inside this one. Each instance has its own registers and memory. A parameter can be a value, or the name of one of the outer component's parameters. Then connect the instances with `port`, after declaring them.

| Connection | From → to |
| --- | --- |
| `port :d => [:first, :d]` | This component's signal → an instance's input |
| `port [:first, :q] => [:second, :d]` | One instance's output → another instance's input |
| `port [:second, :q] => :q` | An instance's output → this component's output or wire |
| `port :clk => [[:first, :clk], [:second, :clk]]` | One signal → several instances |
| `port :a => :copy` | One of this component's signals → another |

The two sides must have the same width, and each destination can have only one source. You may see older code that makes connections with `wire`. Use `port` instead, and keep `wire` for declaring signals.

> [!WARNING]
> A connection to a pin that doesn't exist can be skipped without an error. Send a nonzero value through every connection in your tests.

The next example needs `add_word.rb`. It connects two four-bit adders into an eight-bit one. Adding 1 to `0xff` makes the carry travel through both.

```ruby
# paired_sum.rb
require_relative 'add_word'

class PairedSum < CIRCT::Component
  parameter :half, default: 4
  input :low_a, width: :half
  input :low_b, width: :half
  input :high_a, width: :half
  input :high_b, width: :half
  input :cin
  output :low, width: :half
  output :high, width: :half
  output :cout

  instance :lo, AddWord, bits: :half
  instance :hi, AddWord, bits: :half
  port :low_a => [:lo, :a], :low_b => [:lo, :b]
  port :high_a => [:hi, :a], :high_b => [:hi, :b]
  port :cin => [:lo, :cin]
  port [:lo, :carry] => [:hi, :cin]
  port [:lo, :sum] => :low
  port [:hi, :sum] => :high
  port [:hi, :carry] => :cout
end

def check_pair(dut)
  CIRCT::Test.check(dut, [
    { inputs: { low_a: 15, high_a: 15, low_b: 1, high_b: 0, cin: 0 },
      outputs: { low: 0, high: 0, cout: 1 } }
  ])
end

check_pair(PairedSum.new('byte'))
```

For instances that contain registers, see [Registers in a hierarchy](./simulation.md#registers-in-a-hierarchy). In a test, you can also connect two separate objects with `CIRCT::Component.connect(source_wire, sink_wire)`. That connection exists only in Ruby and isn't compiled.

## Memory ports

Include [`CIRCT::DSL::Memory`](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/memory.rb), then declare a memory such as `memory :cells, depth: 4, width: 8`, which holds four bytes. The sizes must be plain numbers. A memory starts filled with zeros unless you pass an array of starting values with `initial:`. Give a value for every location, and make sure each one fits the width.

Reading an address beyond the end returns zero, and writing there does nothing. In a four-word memory, address 4 doesn't wrap around to word 0.

A memory needs at least one of these ports.

| Port | What it does | With `enable:` off |
| --- | --- | --- |
| `sync_write :cells, clock: :clk, enable: :we, addr: :addr, data: :din` | Writes on a rising edge | Doesn't write |
| `async_read :data, from: :cells, addr: :addr` | Follows the address immediately | Outputs zero |
| `sync_read :data, from: :cells, clock: :clk, addr: :addr` | Reads on a rising edge, and sees the value from before any write on that edge | Keeps its previous output |

The address and data are names of signals. The enable can be a signal, a number or a small expression in the form `[left, operator, right]`, where the operator is `:&`, `:|` or `:^`. For example, `[:we, :&, [:busy, :^, 1]]` writes only when `we` is 1 and `busy` is 0.

You can also declare the ports in a block after `memory`. It provides `write_port`, `async_read_port` and `sync_read_port`, which take the same options, with `output:` naming the output of a read.

### Read and write on the same edge

This example writes 45 over 11 and reads the same address in both ways. The synchronous read returns the old 11, while the asynchronous one shows the new 45. When reading is then turned off, the first keeps its value and the second goes to zero.

```ruby
# history.rb
require 'circt/dsl'
require 'circt/test'

class History < CIRCT::Component
  include CIRCT::DSL::Memory
  input :clk
  input :addr, width: 2
  input :data, width: 8
  input :selected
  input :we
  output :before, width: 8
  output :current, width: 8

  memory :cells, depth: 4, width: 8, initial: [0, 11, 22, 33]
  sync_write :cells, clock: :clk, enable: [:selected, :&, :we],
             addr: :addr, data: :data
  sync_read :before, from: :cells, clock: :clk, addr: :addr, enable: :selected
  async_read :current, from: :cells, addr: :addr, enable: :selected
end

def check_history(dut)
  CIRCT::Test.check(dut, [
    { inputs: { clk: 0, addr: 1, data: 45, selected: 1, we: 1 },
      outputs: { current: 11 } },
    { inputs: { clk: 1 }, commit: true, outputs: { before: 11, current: 45 } },
    { inputs: { clk: 0, selected: 0, data: 99 }, outputs: { current: 0 } },
    { inputs: { clk: 1 }, commit: true, outputs: { before: 11, current: 0 } },
    { inputs: { clk: 0, selected: 1 }, outputs: { current: 45 } }
  ])
end

check_history(History.new('ram'))
```

For a second write port, add another `sync_write`. Each can have its own clock, unless the memory also has starting values, in which case all writes must share one clock to compile. If two ports write the same address on the same edge, the one declared last wins in Ruby. Real memory chips have their own rules for this, so check yours. See also the [library dual-port RAM](./components.md#ram-rom-and-register-files) and [memory timing guide](../components/memory-components.md).

<a id="read-only-images-and-computed-addresses"></a>

### Read-only memory and calculated addresses

A memory with no write port is a ROM. There is also a `readonly:` option, but it doesn't turn off a write port that you have declared.

To read at an address you calculate, use `mem_read_expr(memory_name, address, width: 8)` in a `behavior` block, and always give the width. This example makes a two-bit address from two separate inputs.

```ruby
require 'circt/dsl'
require 'circt/test'

class VectorROM < CIRCT::Component
  include CIRCT::DSL::Memory
  input :bank
  input :entry
  output :target, width: 8
  memory :vectors, depth: 4, width: 8, initial: [0x20, 0x40, 0x90, 0xb0]

  behavior do
    target <= mem_read_expr(:vectors, cat(bank, entry), width: 8)
  end
end

def check_rom(dut)
  CIRCT::Test.check(dut, [
    { inputs: { bank: 1, entry: 0 }, outputs: { target: 0x90 } }
  ])
end

check_rom(VectorROM.new('vectors'))
```

To set up a test in Ruby, `mem_read(name, addr)` and `mem_write(name, addr, data, width)` access the memory directly, without a clock. If you want to choose the contents each time you create the component, the library [ROM](./components.md#ram-rom-and-register-files) provides a `contents:` parameter.

## Lookup tables

The workspace compiler turns `lookup_table` rows into typed selection logic. A repeated key replaces its earlier row, and each missing field uses its own default. On the older RubyGems preview, use this helper only with direct Ruby simulation.

Inside the block, `input` names the signal to look up and each `output` names a result. `entry` adds one row and `add_entries` adds several. A second row for the same code replaces the first. Anything you leave out of a row takes its value from `default`, or zero. You still have to declare the component's ports separately.

```ruby
require 'circt/dsl'
require 'circt/test'

class Decode < CIRCT::Component
  include CIRCT::DSL::Memory
  input :op, width: 2
  output :bytes, width: 3
  output :valid

  lookup_table :formats do |table|
    table.input :op, width: 2
    table.output :bytes, width: 3
    table.output :valid
    table.entry 0, bytes: 1, valid: 1
    table.add_entries(1 => { bytes: 1, valid: 1 }, 2 => { bytes: 2, valid: 1 })
    table.default bytes: 4, valid: 0
  end
end

def check_decode(dut)
  CIRCT::Test.check(dut, [
    { inputs: { op: 2 }, outputs: { bytes: 2, valid: 1 } },
    { inputs: { op: 3 }, outputs: { bytes: 4, valid: 0 } }
  ])
end
check_decode(Decode.new('decoder'))
```

## State machines

The [state machine helper](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/state_machine.rb) describes a controller as a list of states and transitions.

In the workspace, the same declarations drive Ruby simulation and typed compilation. Clocked transitions become registers, `after:` uses a cycle counter and reset takes effect immediately. The compiler reports a Ruby predicate that it cannot turn into hardware. Use a named one-bit input as the condition for a portable design.

| Declaration | What it does |
| --- | --- |
| `state_machine clock: :clk, reset: :rst` | Starts the description. The reset is optional, is active when high and takes effect immediately. |
| `state :idle, value: 0` | Defines a state and its number. Each needs a different number. |
| `initial_state :idle` | Chooses the state after reset |
| `output_state :phase, width: 2` | Shows the current state's number on an output, which you declare separately |
| `output grant: 1` | Sets an output while this state is active. Set every output in every state, because one you leave out can keep its old value. |
| `transition to: :active` | Moves to another state on the next clock edge |
| `when_cond: :request` | Makes a transition wait until this input is 1 |
| `when_cond: proc { … }` | A Ruby-only predicate that returns `true` or `false` |
| `after: n` | Makes a transition wait for `n` clock edges |

Transitions are checked in the order you wrote them, and the first that applies is used. If none does, the state stays the same. Use `after:` on only one transition in each state, because they share a counter, and don't combine it with `when_cond:`, because the condition is ignored.

This example grants a request, waits for the `finished` input and then pauses for two clock edges before returning to idle.

```ruby
require 'circt/dsl'
require 'circt/test'

class Turnaround < CIRCT::SequentialComponent
  include CIRCT::DSL::StateMachine
  input :clk
  input :rst
  input :request
  input :finished
  output :grant
  output :phase, width: 2

  state_machine clock: :clk, reset: :rst do
    state :idle, value: 0 do
      output grant: 0
      transition to: :active, when_cond: :request
    end
    state :active, value: 1 do
      output grant: 1
      transition to: :gap, when_cond: :finished
    end
    state :gap, value: 2 do
      output grant: 0
      transition to: :idle, after: 2
    end
    initial_state :idle
    output_state :phase, width: 2
  end
end

def check_turn(dut)
  phases = [1, 1, 2, 2, 0]
  vectors = phases.each_with_index.flat_map do |phase, i|
    [{ inputs: { clk: 0, request: i.zero? ? 1 : 0, finished: i < 2 ? 0 : 1 }, outputs: {} },
     { inputs: { clk: 1 }, commit: true,
       outputs: { phase: phase, grant: phase == 1 ? 1 : 0 } }]
  end
  CIRCT::Test.check(dut, vectors)
end
check_turn(Turnaround.new('arbiter'))
```

## Vectors

A [vector](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/vec.rb) is a numbered group of signals with the same width. `input_vec :lane, count: 4, width: 8` creates four inputs named `lane_0` to `lane_3`. `output_vec` does the same for outputs, and `vec` for internal signals.

The count and width can both be parameters. `input_vec :lane, count: :lanes, width: :bits` has the same shape as `input :lane, type: vec(:lanes, uint(:bits))`. The same specialization determines the ports in both Ruby and compiled simulations.

To choose an element, write `lane[2]` for a fixed one, or `lane[sel]` to choose with a signal in a `behavior` block. An index beyond the end gives the last element. If your design should report an error or return zero in that case, test for it yourself.

```ruby
# lane_select.rb
require 'circt/dsl'
require 'circt/test'

class LaneSelect < CIRCT::Component
  input_vec :lane, count: 4, width: 8
  input :sel, width: 2
  output :chosen, width: 8
  output_vec :flags, count: 2

  behavior do
    chosen <= lane[sel]
    flags_0 <= lane_0[7]
    flags_1 <= lane_1[7]
  end
end

def check_lane(dut)
  CIRCT::Test.check(dut, [
    { inputs: { lane_0: 0x80, lane_1: 2, lane_2: 4, lane_3: 7, sel: 2 },
      outputs: { chosen: 4, flags_0: 1, flags_1: 0 } },
    { inputs: { sel: 3 }, outputs: { chosen: 7 } }
  ])
end

check_lane(LaneSelect.new('select'))
```

The numbered pin names and indexed elements address the same signals.
Use `flags[0] = lane[0][7]` inside the hardware block or write the
numbered pin as in the example. To drive the vector from a testbench,
call `dut.poke(:lane, [128, 2, 4, 7])`. To update just the last element,
use `dut.poke(:lane_3, 9)`. Inspect the specialized type with
`dut.definition[:lane].type`.

## Bundles

A [bundle](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/bundle_type.rb) is a group of signals that belong together but can have different widths and directions. Define one as a subclass of `CIRCT::Sim::Bundle` with a `field` for each signal. A field is a one-bit output unless you say otherwise. If you name a bundle `rx`, its field `valid` becomes the port `rx_valid`.

Define the directions from the point of view of the side that starts a transfer. Each component then either keeps those directions or reverses them.

| Declaration | Directions |
| --- | --- |
| `input_bundle :p, Bus` | Kept as defined |
| `output_bundle :p, Bus` | Reversed |
| Either one, with `flipped: true` | Reversed |
| Either one, with `flipped: false` | Kept as defined |

> [!NOTE]
> The names are easy to misread. `output_bundle` is the one to use on the *receiving* side. Check the resulting ports after connecting two components.

This example is the receiving side of a simple write bus, based on part of the AXI-Lite standard. The address and the data have separate handshakes. In the first test only the address is accepted, and in the second the data follows. A complete AXI-Lite port would also need to remember pending transfers, support writing single bytes and send a response.

```ruby
# write_port.rb
require 'circt/dsl'
require 'circt/test'

class WriteBus < CIRCT::Sim::Bundle
  field :awaddr, width: 32
  field :awvalid
  field :awready, direction: :input
  field :wdata, width: 32
  field :wvalid
  field :wready, direction: :input
end

class WritePort < CIRCT::Component
  output_bundle :bus, WriteBus
  input :address_space
  input :data_space
  output :take_address
  output :take_data
  output :offset, width: 12
  output :payload, width: 32

  behavior do
    bus_awready <= address_space
    bus_wready <= data_space
    take_address <= address_space & bus_awvalid
    take_data <= data_space & bus_wvalid
    offset <= bus_awaddr[11..0]
    payload <= bus_wdata
  end
end

def check_write(dut)
  CIRCT::Test.check(dut, [
    { inputs: { bus_awaddr: 0x1010, bus_wdata: 42, bus_awvalid: 1, bus_wvalid: 1,
                address_space: 1, data_space: 0 },
      outputs: { take_address: 1, take_data: 0, offset: 16 } },
    { inputs: { bus_awvalid: 0, data_space: 1 },
      outputs: { take_address: 0, take_data: 1, payload: 42 } }
  ])
end

check_write(WritePort.new('port'))
```

In a design you plan to compile, use the joined names such as `bus_awvalid`. `bus.awvalid` works only in Ruby.

In tests, the object has a [bundle instance](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/bundle.rb) in `@bus`. Its `fields` and `to_h` give you the wires, and `field_direction(name)` gives the direction after any reversal. `connect_to(other_bundle)` connects the fields that have matching names and opposite directions. It doesn't check widths. The bundle class itself has `fields`, `field_names`, `field_def(name)` and `total_width`. For a smaller example see [ready/valid grouping](../basics/ports-and-interfaces.md#group-readyvalid-signals).

## Compilation and export

With the [compiler installed](../installation/dev-environment.md), save this as `export_sum.rb` beside `add_word.rb` and `paired_sum.rb` and run `bundle exec ruby export_sum.rb`. It writes one design in four formats.

<!-- test:compiled -->
```ruby
require_relative 'paired_sum'

design = CIRCT.compile(PairedSum, frontend: :ruby, top: 'ByteSum')
raise 'top' unless design.top_name == 'ByteSum'
raise 'interface' unless design.interface.map { |p| p.name.to_s }.include?('cout')
File.write('sum.fir', design.firrtl)
File.binwrite('sum.mlirbc', design.bytecode)
File.write('sum.mlir', design.mlir)
File.write('sum.sv', CIRCT::Codegen.verilog(design))
```

Choose the name of the exported module with `top:`. If you don't, the name comes from the Ruby class, converted to lower case with underscores.

A component class also has [its own export methods](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/circt/typed/component.rb), where the option is called `top_name:`.

| Output | Class methods |
| --- | --- |
| A design | `to_circt_design(top_name:, parameters:, fresh:)`. All three keywords are optional. |
| MLIR text | `to_mlir_hierarchy` or `to_circt_design.mlir` |
| Ruby hardware operations | `elaborate.items` before compilation, `to_circt_design.top` or `to_circt_design.flat` after compilation |
| FIRRTL | `export(:firrtl)` or `to_circt_design.firrtl` |
| Verilog | `to_verilog` |
| Runtime JSON | `to_circt_design.runtime_json`. To run a design later, use a [saved model](./simulation.md#save-a-model-and-run-it-later). |

The text formats always include the components inside this one. If you compare `sum.fir` with `sum.mlir`, you can see how [LLVM CIRCT translates](./compiler.md#compile-firrtl) the `reduce_xor` in `AddWord`. See [export options](./export.md) and [compiler diagnostics](./compiler.md).

<a id="regenerate-and-test-a-class"></a>

### Turn a design back into Ruby

Run this in the same directory after the previous example. It reads the saved bytecode, creates Ruby classes from it and tests them.

The classes remember the design they came from. `fresh: true` tells the compiler to ignore that and start again from the Ruby code, so that the test really covers the new classes.

<!-- test:compiled -->
```ruby
require 'circt/import'
require 'circt/raise'
require 'circt/test'

mlir = File.binread('sum.mlirbc')
report = CIRCT::Import.from_mlir(mlir, top: 'ByteSum', strict: true)
raise report.diagnostics.inspect unless report.success?
raised = CIRCT::Raise.to_components(report.modules, top: 'ByteSum', strict: true)
raise raised.diagnostics.inspect unless raised.success?
part = raised.components.fetch('ByteSum')
copy = CIRCT.compile(part, frontend: :ruby, top: 'Again', fresh: true)
raise 'wrong top' unless copy.top_name == 'Again'
CIRCT::Test.check(part.new('copy'), [
  { inputs: { low_a: 15, high_a: 15, low_b: 1, high_b: 0, cin: 0 },
    outputs: { low: 0, high: 0, cout: 1 } }
])
```

To get Ruby source files instead of classes in memory, see [Generate Ruby from a design](./import.md#create-ruby-from-a-design). Older code may use `import_circt_mlir`, `raise_circt_components`, `raise_circt_sources` or `raise_circt` from `CIRCT::Codegen`. They still work and do the same things.

<a id="cross-engine-checks"></a>

## Compare Ruby with the compiled design

Run the same vectors on the Ruby object and on a compiled session, to make sure that compiling didn't change the behavior. Only code inside hardware blocks is compiled. If you write your own Ruby `propagate` method, the compiler knows nothing about it.

[Build the native interpreter](../installation/dev-environment.md#build-the-native-simulation-engines) and save this beside `address.rb` and `history.rb`. Loading those files runs their checks in Ruby. The loop then repeats the checks on the compiled versions.

<!-- test:native -->
```ruby
require_relative 'address'
require_relative 'history'
require 'circt/sim/rust'

{ Address => method(:check_address), History => method(:check_history) }.each do |part, test|
  design = CIRCT.compile(part, frontend: :ruby, top: part.name)
  CIRCT::Session.open(design, backend: :interpreter) { |sim| test.call(sim) }
end
```

If the results differ, look at the first failing row and check the widths and the clock level before it. A [recorded waveform](../tools/debugging.md) shows what happened around that moment. The gate simulator returns values in a [different format](./gate-level.md#how-values-are-packed), so convert them before comparing.
