---
title: "Ruby DSL syntax and semantics"
tags:
  - reference
  - ruby
  - dsl
---

`require 'circt/dsl'` provides the Ruby classes for describing hardware. A class defines a circuit. An instance binds parameters and holds wire values and state. A [compiler invocation](./compiler.md) captures the elaborated circuit in a verified design. A testbench can exercise the Ruby instance or a [simulation session](./simulation.md) built from the design.

| Task | Reference |
| --- | --- |
| Set the shape of a component | [Ports and wires](#ports-and-internal-wires), [parameters](#parameter-binding) |
| Build a datapath | [Behavior](#combinational-behavior), [operators](#operators-and-widths), [selection](#multiplexers-and-decode-tables) |
| Update state | [Clocked blocks](#clocked-behavior), [memory](#memory-ports), [state machines](#state-machines) |
| Compose components | [Instances](#instances-and-connections), [vectors](#vectors), [bundles](#bundles) |
| Check the implementation | [Compile and export](#compilation-and-export), [replay vectors](#cross-engine-checks) |

For a short introduction, start with [a masked write](../basics/ruby-dsl-fundamentals.md). Run direct examples with the [SDK](../installation/ruby-sdk.md) or from the workspace with `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib example.rb`. For scripts that refer to previous examples, use the filename in the first comment and keep the files in the same directory.

## Ports and internal wires

The following component adds two equal-width words and a carry bit. The maximum unsigned sum for four-bit operands is 31. Five internal bits hold the complete result, while the output word takes only the low four.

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

A port name becomes a method inside the hardware block. Use distinct names for pins, internal signals, local expressions and DSL helpers. Assigning to a Ruby variable named `sum` in the same block can hide the output method.

| Class declaration | Meaning |
| --- | --- |
| `input :a, width: :bits` | A readable pin driven by the caller. Width is a positive integer or a parameter symbol. |
| `input :cin, default: 0` | A one-bit pin with default metadata. Drive it explicitly in tests. New Ruby input wires start at zero even when the declaration supplies a nonzero default. |
| `output :sum, width: :bits` | A readable pin driven by hardware in this component or a child. |
| `wire :total, width: :extended` | A named internal signal with no external pin. Use it to connect blocks, expose a probe or carry state. |

Declare one name per call. Omitted widths are one. For a computed input default, the compiler evaluates a zero-argument lambda with parameter values in instance variables. A one-argument lambda receives the resolved width. A two-argument lambda also receives the parameter hash. The [ports module](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/ports.rb) records class declarations in order. A testbench uses `part.inputs.fetch(:a)`, `part.outputs.fetch(:sum)` and `part.internal_signals.fetch(:total)` for the actual [wire objects](./simulation.md#ruby-signals-and-wires).

## Parameter binding

`parameter :bits, default: 8` defines a setting for construction. `AddWord.new('add', bits: 4)` binds one instance. `CIRCT.compile(AddWord, frontend: :ruby, top: 'Nibble', parameters: { bits: 4 })` selects the corresponding compiled interface. Driving pins later leaves the interface unchanged.

1. The constructor binds ordinary defaults and explicit overrides.
2. It evaluates callable defaults in declaration order, with earlier values available as instance variables. In `AddWord`, `@bits` is already four when the lambda computes `@extended`. An explicit `extended:` skips that computation.
3. It resolves port and wire widths and constructs children with their bound parameters.

Use `param(:bits)` in a hardware block. The receiver there is an evaluator, so `@bits` belongs in the default lambda. For a combinational port width use `port_width(:sum)` or `sum.width`. In a clocked block use the signal's `width` or a declared parameter.

`parameter_values` returns all bound values, including computed defaults. Undeclared constructor keywords can be ignored. The class metadata methods `_ports(settings)` and `_signals(settings)` inspect declarations. A partial settings hash can leave a computed width based on class defaults. For the bound interface pass `part.parameter_values` or inspect the actual wires. See the [library parameter list](./components.md#parameters-and-fixed-widths).

## Combinational behavior

A `CIRCT::Component` has one `behavior` definition. A later definition replaces it. During Ruby execution a [simulation context](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/sim/context.rb) computes values. During compilation a [synthesis context](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/synth/context.rb) builds expressions, assignments and local nets from the same block.

- `sum <= expr` drives a destination. `part_sum = expr` binds a Ruby variable to an expression. A variable binding creates no register.
- `lit(value, width: n)` expresses an integer at a specific width. Choose widths for constants, especially zero, minus one and masks. For a trailing zero byte use `lit(0, width: 8)`. A bare zero in a concatenation occupies one bit.
- `local(:difference, a - b, width: 8)` binds a named intermediate with a width boundary. A combinational local can be traced to its declaration during lowering. Omitting `width:` keeps the expression width, even when its current value is zero. Use an explicit width to narrow the value before slicing, concatenating or comparing it.
- `out <= (a < b)` needs parentheses because Ruby also parses `<=` as a comparison. Use `a.ule(b)` for an unsigned less-than-or-equal comparison when `a` might itself be a destination.
- Use Ruby `if`, iteration and array operations to build logic from **parameters and constants**. A signal is a proxy object and Ruby considers it truthy even at hardware zero. Use `mux`, hardware comparisons and bitwise operators for run-time decisions.

Reads in a combinational block can see an earlier assignment to the same signal. The direct evaluator publishes each destination's final value on exit. Keep a single clear driver and assign all paths. An unassigned value in Ruby can retain an earlier result. Use an explicit register if retention is part of the specification.

## Operators and widths

For [synthesized expressions](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/synth/expr.rb), let `a` have width `m`, `b` have width `n` and `w` be the larger width. Inputs carry bit patterns. Widths below are before destination resizing. A narrower destination retains low bits.

| Expression | Bits | Operation |
| --- | --- | --- |
| `a & b`, `a \| b`, `a ^ b` | `w` | Bitwise AND, OR, XOR |
| `~a` | `m` | Invert within the operand width |
| `a + b` | `w + 1` | Include a carry position. Chained additions grow at each operator. |
| `a - b` | `w` | Subtract. Detect unsigned borrow separately with `a < b`. |
| `a * b` | `m + n` | Full product |
| `a / b`, `a % b` | `m` | Unsigned quotient and remainder |
| `a << b`, `a >> b` | `m` | Logical shifts. Widen the left operand first to retain more high bits. |
| `a == b`, `a != b` | 1 | Equality and inequality |
| `a < b`, `a > b`, `a.ule(b)`, `a.uge(b)` | 1 | Unsigned ordering. Input signals also accept `<=` and `>=`. |
| `a.slt(b)`, `a.sle(b)`, `a.sgt(b)`, `a.sge(b)` | 1 | Signed two's-complement ordering |
| `a.shrs(b)` | `m` | Arithmetic right shift using an unsigned amount |
| `a.divs(b)`, `a.mods(b)` | `m` | Signed quotient truncated toward zero and remainder with the dividend's sign |
| `reduce_and(a)`, `reduce_or(a)`, `reduce_xor(a)` | 1 | All ones, any one, odd number of ones |

For signed operations, use operands with the same width. The result remains a bit pattern. [Halving a negative number](../basics/signals-and-types.md#shift-or-divide-a-negative-number) shows why `shrs` and `divs` can differ by one. For a zero divisor the two-state operators return zero. Signal an error separately if your interface needs one. The [library ALU](./components.md#alu-flag-contract) returns zero and raises a flag for that case.

### Underflow and widening

Subtraction wraps at the larger operand width before assignment. Eight-bit `0 - 1` produces `0xff`. Writing it to a 16-bit output yields `0x00ff` in Ruby and in compiled hardware. Compare the operands before subtraction if you need the borrow.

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

### Slices, concatenation and replication

Index zero is the least significant bit. `a[7..4]` includes both endpoints and takes four bits. Three dots exclude the final endpoint in either direction. Both `a[7...4]` and `a[5...8]` select bits 7 through 5, with bit 7 most significant. For `a = 0x80` both return `4`. An empty range such as `a[3...3]` raises `ArgumentError`. `a[position]` on an input signal selects one bit dynamically, which [lowers to shift and mask](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/synth/bit_select.rb). Keep the index in range.

`cat(high, low)` and `high.concat(low)` place the first argument in the most significant position. The result has the sum of the operand widths. `a.replicate(k)` repeats the whole input `k` times. For a sign extension from 8 to 16 bits, copy bit seven eight times and concatenate the original byte on the right.

## Multiplexers and decode tables

`mux(test, high, low)` and `if_else(test, high, low)` select `high` when a one-bit test is one. Both arms describe hardware. Give them the same width, since the Ruby value may take the selected arm's width and synthesis can widen to the larger arm.

`case_select(selector, choices, default: 0)` accepts integer labels or groups such as `[0, 2]`. The selector is unsigned. A two-bit selector cannot match `4`, even when the input is zero. The first matching choice wins. An unmatched selector takes the default. The result uses the widest branch or default and can feed another DSL expression.

The operand decoder below handles a zero extension, a sign extension, a double-width left shift and a reserved code. The independent bit selector reads the original operand.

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

`case_expr(selector, choices, default: 0, width: n)` applies the same matching rules with an explicit result width. Each narrow branch wraps at its own width before extension. Clocked blocks have their own grouped [`case_of` expression](#clocked-behavior).

## Clocked behavior

Inherit `CIRCT::SequentialComponent` and include [`CIRCT::DSL::Sequential`](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/sequential.rb). If the same class has a combinational `behavior` block, include `CIRCT::DSL::Behavior` before `CIRCT::DSL::Sequential`. For a class with memory, include `CIRCT::DSL::Memory` first.

| `sequential` keyword | Meaning |
| --- | --- |
| `clock:` | Required symbol naming the clock. A low-to-high transition triggers sampling. |
| `reset:` | Optional reset signal. With no signal, there is no external reset path. |
| `reset_kind:` | `:async` by default, or `:sync` to sample reset only on the rising edge. Other values raise `ArgumentError`. |
| `reset_active_low:` | `true` asserts on zero, `false` on one. If omitted, the names `rstn` and `resetn` and suffixes `_n`, `_l`, `_rstn` and `_resetn` select active low. |
| `reset_values:` | Hash from state names to integer values or parameter symbols. Supply entries for every register that must reset. A symbol resolves against that instance's bindings. |
| `initial_values:` | A separate power-on image. The direct evaluator starts from resolved reset values with initial values overlaid. Reset subsequently reapplies the reset values. Verify initial-state support for each target. |

On an active edge, all right-hand sides read the same pre-update state. A held register feeds its old value back into the next-state expression. Combinational outputs settle again after the state changes. For direct testing, propagate the low and high levels separately. Calling `propagate` repeatedly with a held high clock cannot create another rising edge.

### Clocked cases and priority

`case_of(selector, choices)` accepts an integer or array of integers as a key and `:default` inside the hash. The result width follows the first expression, or eight for a plain numeric first value. `if_chain(width: n)` builds an ordered selector. Chain `when_cond(condition, value)` calls and end with `else_val(value)`. The first match wins. An omitted fallback supplies zero, so use `else_val(q)` to hold a register.

This address register gives a redirect priority over a stall. The format selects how many bytes to advance. The final increment crosses the eight-bit boundary. `previous` captures the value of `pc` from before each edge.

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

[Vector inputs persist](../basics/testing-with-rspec.md#vector-fields-and-clock-semantics) until changed. After the redirect the next row leaves `stall` high. The redirect target is therefore held for another edge before advancing from `0xfe` to `0x02`.

The Ruby instance methods `read_reg(:pc)` and `write_reg(:pc, value)` expose internal sequential state for test setup. A direct write bypasses normal clock and enable logic. For a test portable across backends, reach the state through reset, load and other public controls. See [flip-flops](./components.md#flip-flops-and-latches) and [registers and counters](./components.md#registers-and-counters) for the library update equations.

### Multiple clocks

Give each register one owning block. Several `sequential` blocks can use the same clock or different clocks. For simultaneous edges, drive all clock inputs before propagation. This example first writes 12, then writes 45 while another block samples the previous 12.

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

A session's `step(:send_clk, :receive_clk)` groups the two rising edges. Two successive `step` calls would allow the receiver to observe the updated value. This example specifies simulation ordering. A physical transfer between unrelated clocks needs a suitable clock-domain crossing design.

## Instances and connections

[`instance(name, component_class, **parameters)`](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/structure.rb) declares a child. Each instance has independent state. Literal parameters fix its configuration. A symbol matching a parent parameter forwards the bound parent value. Declare the instances before their `port` mappings.

| Connection form | Meaning |
| --- | --- |
| `port :d => [:first, :d]` | Parent signal to child input |
| `port [:first, :q] => [:second, :d]` | Child output to sibling input |
| `port [:second, :q] => :q` | Child output to parent output or wire |
| `port :clk => [[:first, :clk], [:second, :clk]]` | One source to several child inputs |
| `port :a => :copy` | Direct connection between parent signals |

`wire` also accepts an older mapping form. Use `port` for connections and `wire` to declare named internal signals. Match widths and use one driver per destination. The Ruby structure builder can skip a connection to an unresolved pin. Test a nonzero value through each path.

The next example needs `add_word.rb`. Two four-bit adders share a carry path. Adding one to `0xff` makes the carry traverse both stages with no clock.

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

For registered child modules, see [the two-stage hierarchy](./simulation.md#registers-in-a-hierarchy). For testbench wiring between existing instances, use `CIRCT::Component.connect(source_wire, sink_wire)`. Declare a hierarchy with `instance` and `port` when it must appear in a compiled module.

## Memory ports

Include [`CIRCT::DSL::Memory`](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/memory.rb). A declaration such as `memory :cells, depth: 4, width: 8` allocates four byte locations. `initial:` accepts an array of words. The default image is zero. Use concrete integer dimensions and a complete, width-correct initial image. The storage address width is the ceiling of log₂(depth). The full address is checked before narrowing. An out-of-range read returns zero and an out-of-range write leaves the memory unchanged. Address 4 on a four-word RAM cannot alias word zero.

| Declaration | Timing |
| --- | --- |
| `sync_write :cells, clock: :clk, enable: :we, addr: :addr, data: :din` | Sample address, data and enable on a rising edge. Update if enabled. |
| `async_read :data, from: :cells, addr: :addr` | Follow the selected word as the circuit settles. An optional false `enable:` drives zero. |
| `sync_read :data, from: :cells, clock: :clk, addr: :addr` | Capture the pre-write word on the active edge. An optional false `enable:` holds the previous result. |

Address and data operands name signals. The enable can be a symbol, an integer or a nested `[left, operator, right]` expression using `:&`, `:|` and `:^`. A port samples bit zero. For example, `[:we, :&, [:busy, :^, 1]]` writes only while requested and idle.

A declaration can instead yield a port builder. Its `write_port` takes `clock:`, `enable:`, `addr:` and `data:`. Its `async_read_port` takes `addr:` and `output:`. Its `sync_read_port` additionally takes `clock:`. Both reads accept `enable:`. These methods register ports on the enclosing memory.

### Read and write on the same edge

The synchronous read below captures 11 and the asynchronous read shows the newly written 45. Disabling both reads makes the distinction visible again. The registered output holds 11 and the live output clears.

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

Add another `sync_write` for a second port. Each write responds to its own clock. Compiling writable memory with an initial image requires all writes to share one clock. The Ruby model samples all eligible operations together and applies writes in declaration order. For the same address on the same edge, the last enabled write wins. Check target hardware behavior for collisions. See the [library dual-port RAM](./components.md#ram-rom-and-register-files) and [memory timing guide](../components/memory-components.md).

### Read-only images and computed addresses

Omit write ports to model a ROM. The declaration accepts `readonly:`, but that flag alone does not disable a declared write. `mem_read_expr(memory_name, address, width: 8)` performs a combinational read with a computed address. Specify the word width. The example combines a bank bit and an entry bit into a two-bit address.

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

For testbench setup the memory mixin exposes `mem_read(name, addr)` and `mem_write(name, addr, data, width)`. Use an in-range address and the declared width. These direct accesses bypass port enables and clock timing. For a programmable initial image the library [ROM](./components.md#ram-rom-and-register-files) provides a `contents:` parameter.

## Lookup tables

The `lookup_table` helper is for direct Ruby simulation in this release. The current compiler path can accept a class containing a lookup table without reproducing its output logic. Use [`case_select`](#multiplexers-and-decode-tables) or an initialized ROM for a compiled decoder.

The builder's `input` names the selector. Declare one `output` per result. `entry` sets a row, and `add_entries` merges multiple rows by code. A new row for an existing code replaces that row. Missing fields take the corresponding `default` value or zero. Declare the component's actual input and output ports separately.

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

The [state-machine helper](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/state_machine.rb) also runs directly in Ruby. For a compiled controller, use an [explicit state register](../components/state-machines.md#make-the-state-register-explicit) and express delays with counters. A successful compile alone cannot confirm that helper-defined transitions survived.

- `state_machine clock: :clk, reset: :rst` accepts an optional active-high reset. An asserted reset restores the initial state and clears delay counters during propagation.
- `state :idle, value: 0` declares the encoding. Use unique codes. `initial_state :idle` selects the initial state. `output_state :phase, width: 2` exposes it through a separately declared output.
- `output grant: 1` applies whenever that state is active. Assign every state-dependent output in each state. An omitted output can retain an old value in the Ruby model.
- `transition to: :active` is unconditional. `when_cond: :request` tests whether that input equals one. `when_cond: proc { in_val(:pending).zero? }` evaluates a Ruby predicate on the component. Return an actual Boolean from a predicate.
- Transitions are checked on a rising edge in declaration order. The first match wins. With no match, state holds. `after: n` advances a per-state counter when that transition is checked. A taken transition clears the source state's counter. Use one timed transition per state because delayed transitions share that counter. A delay takes precedence over a condition on the same transition.

In this model, a request starts a grant, draining the pending count enters a waiting state, and two further edges restore idle. The output changes on entry into a state.

```ruby
require 'circt/dsl'
require 'circt/test'

class Turnaround < CIRCT::SequentialComponent
  include CIRCT::DSL::StateMachine
  input :clk
  input :rst
  input :request
  input :pending, width: 2
  output :grant
  output :phase, width: 2

  state_machine clock: :clk, reset: :rst do
    state :idle, value: 0 do
      output grant: 0
      transition to: :active, when_cond: :request
    end
    state :active, value: 1 do
      output grant: 1
      transition to: :gap, when_cond: proc { in_val(:pending).zero? }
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
    [{ inputs: { clk: 0, request: i.zero? ? 1 : 0, pending: i < 2 ? 1 : 0 }, outputs: {} },
     { inputs: { clk: 1 }, commit: true,
       outputs: { phase: phase, grant: phase == 1 ? 1 : 0 } }]
  end
  CIRCT::Test.check(dut, vectors)
end
check_turn(Turnaround.new('arbiter'))
```

## Vectors

A [vector](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/vec.rb) groups signals of equal width. `input_vec :lane, count: 4, width: 8` creates four byte input ports named `lane_0` through `lane_3`. `output_vec` creates output ports using the same convention. `vec` with no direction groups internal signals in the Ruby instance. `direction: :input` or `:output` selects the corresponding port form.

For public ports prefer a fixed `count:`. The class generates the flattened declarations using the count known at declaration time. A changed count parameter can make the instance and compiled port list disagree. A symbolic element width can still bind to a parameter.

A constant expression such as `lane[2]` selects a wire. A signal index such as `lane[sel]` in a combinational read builds a mux. The current direct evaluator clamps indices to the element range, while [synthesis](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/synth/context.rb) uses the final element as the unmatched choice. Define explicit handling for invalid codes if the protocol requires an error or a zero result.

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

Use the flattened names for output assignments and clocked blocks. For a register bank with a run-time write address, use [clocked memory ports](#memory-ports) or the [library register file](../components/memory-components.md#two-register-reads-in-one-cycle).

In Ruby, declaring `lane` also creates an instance variable `@lane` holding a [`VecInstance`](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/sim/vec.rb). These methods are useful inside a component-specific testbench helper.

| Instance method | Result |
| --- | --- |
| `name`, `count`, `element_width`, `total_width` | Identifier, element count, bits per element and their product |
| `index_width` | Bit length of `count - 1`, constrained to the range 1 through 32 |
| `elements`, `[i]` | Wire array or one wire at an integer index |
| `each`, `each_with_index`, `map` | Iterate over wires |
| `values`, `set_values(array)` | Read all integers or set successive elements. Extra values are ignored and a short array leaves the tail unchanged. |
| `[i] = value` | Write one element from Ruby. The instance requires a constant integer index. |

## Bundles

A [bundle](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/sim/bundle.rb) groups fields with independent widths and directions. Define a subclass of `CIRCT::Sim::Bundle`. `field` defaults to a one-bit output. The class provides `fields`, `field_names`, `field_def(name)` and `total_width`. A field named `valid` under `rx` becomes the port `rx_valid`.

| Declaration | Effective direction |
| --- | --- |
| `input_bundle :p, Bus` | Preserve the bundle's fields, equivalent to `flipped: false` |
| `output_bundle :p, Bus` | Reverse every field, equivalent to `flipped: true` |
| `input_bundle :p, Bus, flipped: true` | Reverse every field explicitly |
| `output_bundle :p, Bus, flipped: false` | Preserve every field explicitly |

Choose a reference endpoint when defining the class. The following subset of AXI-Lite uses the initiator's perspective for the address and data channels. The receiving component flips the fields. An address can transfer before the associated data. The first vector accepts only the address, and the second accepts the held data. A complete write interface would also need storage for pending transfers, byte strobes and a response channel.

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

Inside compiled logic, use the flattened names. The Ruby evaluator also supports field access such as `bus.awvalid`. The component's `@bus` [bundle instance](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/bundle.rb) exposes the field wires through `fields` and `to_h`. `field_direction(name)` accounts for flipping. `connect_to(other_bundle)` wires matching fields with complementary directions in a Ruby testbench. Check widths and required field names before connecting. For a smaller example see [ready/valid grouping](../basics/ports-and-interfaces.md#group-readyvalid-signals).

## Compilation and export

With the [compiler installed](../installation/dev-environment.md), save this script beside `add_word.rb` and `paired_sum.rb`. Run `bundle exec ruby export_sum.rb`. The workspace SDK supplies the FIRRTL input, verified MLIR text, binary bytecode and Verilog from one design.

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

A component's `verilog_module_name` derives a snake-case identifier from its class and namespace, skipping the library's framework namespace segments. Use `top:` with `CIRCT.compile` or `top_name:` on a component class to choose the exported symbol explicitly. The [class-level API](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/dsl/codegen.rb) also supports the following views.

| Output | Class methods |
| --- | --- |
| Verified design | `to_circt_design(top_name:, parameters:, fresh:)`. All three keywords are optional. |
| Complete MLIR | `to_ir`, `to_mlir`, `to_circt`, `to_mlir_hierarchy`, `to_ir_hierarchy`, `to_circt_hierarchy` |
| Typed nodes | `to_circt_nodes` for a freshly generated top, `to_flat_circt_nodes` for flattened logic |
| FIRRTL compiler input | `to_firrtl` or `to_firrtl_hierarchy` for the complete circuit |
| Verilog | `to_verilog` or `to_verilog_hierarchy`. Both export the full dependency hierarchy. |
| Runtime JSON | `to_circt_runtime_json` for compatible low-level consumers. For session replay use a [saved model](./simulation.md#save-and-replay-the-pipeline). |

The FIRRTL and MLIR text exports include child definitions. Inspect `design.top` for just the typed top. Compare `sum.fir` and `sum.mlir` to follow the `reduce_xor` in `AddWord` through [CIRCT lowering](./compiler.md#compile-firrtl). See [export options](./export.md) and [compiler diagnostics](./compiler.md).

### Regenerate and test a class

After exporting the sum, run the next script in the same directory. The importer reads the bytecode. The raising pass constructs Ruby classes. Compiling with `fresh: true` emits FIRRTL and regenerates MLIR from those definitions. Both `to_firrtl(fresh: true)` and `to_mlir_hierarchy(fresh: true)` also bypass stored imports. The carry test checks a behavior that a pin-count comparison would miss.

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

For editable source strings or files, see [regenerating Ruby](./import.md#regenerate-ruby). The `CIRCT::Codegen` compatibility entry points `import_circt_mlir`, `raise_circt_components`, `raise_circt_sources` and `raise_circt` delegate to the corresponding import and raising facilities. Load `circt/raise` for the raising methods.

## Cross-engine checks

Keep host activity such as file I/O, instruction dispatch and test data generation outside the circuit. A handwritten Ruby `propagate` method alone supplies no hardware expression for the compiler. To check the generated design, run identical vectors through both the reference instance and the compiled session.

Install the [native interpreter](../installation/dev-environment.md#add-native-simulation). Save the following script beside `address.rb` and `history.rb`. Requiring those files runs the direct tests first. The compiled tests check the same edge-by-edge priority and memory ordering.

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

For a mismatch, inspect the first failing vector, the actual bound widths and the previous clock level. Record a [waveform](../tools/debugging.md) at the same reset and edge boundaries. For a gate-level comparison, [unpack the output masks](./gate-level.md#bus-values-and-lane-masks) before comparing them to the integer values.
