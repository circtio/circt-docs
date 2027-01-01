---
title: "Typed generators and ready/valid ports"
tags:
  - basics
  - ruby
  - verification
---

A producer sends two unsigned numbers. The consumer sometimes stalls.
You need to preserve the carry and keep the result stable until the
consumer accepts it. This guide builds that circuit and tests the first
cycle in which the buffer can accept another request.

## Moving between the two Ruby syntaxes

Both `CIRCT::Component` and `CIRCT::TypedRawComponent` compile through the same typed builder. Keep existing component declarations and arithmetic as written. With two four-bit inputs, the original DSL's `a + b` can drive a five-bit sum. In a typed generator, use `a.add_full(b)` for that result. Typed `a + b` wraps to four bits. Keep one syntax per hierarchy.

Use the [workspace](../installation/getting-started.md#get-the-workspace)
with its pinned submodules. Run the complete
[buffered adder](https://github.com/circtio/circt-docs/blob/main/examples/typed.rb)
from the workspace root.

```sh
bundle exec ruby packages/circt-docs/examples/typed.rb
```

The default run uses Ruby. It requires no Scala, CIRCT tools or native
simulator. Save the first block as `buffered_adder.rb` and the test as
`test_adder.rb` in the same directory. Run `bundle exec ruby test_adder.rb`.
For an interactive session, start `bundle exec irb -r ./buffered_adder.rb`
and enter the test, starting with `dut =`.

## Declare the two interfaces

```ruby
# buffered_adder.rb
require 'circt/components'
require 'circt/test'

class BufferedAdder < CIRCT::TypedComponent
  parameter :bits, default: 8
  io :requests, -> { flipped(decoupled(bundle(a: uint(bits), b: uint(bits)))) }
  io :results, -> { decoupled(uint(bits + 1)) }

  behavior do
    fifo = instance(:buffer, CIRCT::IP::Queue, entries: 1, type: uint(bits + 1), pipe: true)
    requests.ready <= fifo.enq.ready
    fifo.enq.valid <= requests.valid
    fifo.enq.bits <= requests.bits.a.add_full(requests.bits.b)
    results <= fifo.deq
  end
end
```

The lambdas run during elaboration, after Ruby has the parameter values.
`TypedComponent` supplies a clock and reset to the queue. For a design
with explicit clock ports or no clock, start with `TypedRawComponent`.

`decoupled` puts `valid` and `bits` on the producer side and `ready` on
the consumer side. `flipped` reverses the whole request interface. Use
`io` to preserve that mixture of directions. The last connection drives
the output data forward and sends the consumer's `ready` back to the queue.

## Hold a result under backpressure

```ruby
# test_adder.rb
require_relative 'buffered_adder'

dut = BufferedAdder.new(bits: 4).reset
dut.poke(:results, ready: false)
dut.poke(:requests, valid: true, bits: {a: 15, b: 1})
dut.expect([:requests, :ready], true)
dut.step

dut.poke(:requests, valid: true, bits: {a: 2, b: 3})
dut.expect([:requests, :ready], false)
dut.expect_partial(:results, valid: true, bits: 16)
dut.step

dut.poke(:results, ready: true)
dut.expect([:requests, :ready], true)
dut.expect_partial(:results, valid: true, bits: 16)
dut.step
dut.expect_partial(:results, valid: true, bits: 5)
```

A transfer happens on an edge with both `valid` and `ready` asserted.
Here is what the consumer sees immediately before each rising edge.

| Edge | Input | Output ready | Input ready | Result | What happens on the edge |
| --- | --- | --- | --- | --- | --- |
| 1 | 15 + 1 | 0 | 1 | Invalid | The queue stores 16 |
| 2 | 2 + 3 | 0 | 0 | 16 | The queue holds 16 |
| 3 | 2 + 3 | 1 | 1 | 16 | The consumer takes 16 and the queue stores 5 |

Try changing `pipe: true` to `pipe: false`. The third input-ready
expectation now fails. The producer must wait one more cycle for space.

Use `expect` for complete values. Use `expect_partial` for selected fields,
including cases where the payload is invalid and only `valid` matters.
`evaluate` settles combinational logic. `commit` samples pending edges.
`step` drives a clock low and then high, sampling the rising edge.

## Use the same test across engines

After [compiler and simulator setup](../installation/dev-environment.md),
run the same script with `interpreter`, `jit`, `compiler`, `arcilator` or
`verilator`. The first three select the Rust engines. The separate
`ruby` option runs the reference interpreter.

```sh
bundle exec ruby packages/circt-docs/examples/typed.rb verilator
BACKENDS=ruby,interpreter bundle exec rake packages:chisel
```

`CIRCT::Test.simulate` pulses reset before yielding. Use
`CIRCT::Test.simulate_raw` for explicit startup or combinational logic.
Use `seed:` for reproducible stimulus, `timeout:` for a cycle limit and
`waves:` for a VCD trace. Treat an uninitialized register or a memory
collision with undefined behavior as unspecified until valid.

For an example with several producers, run
`bundle exec ruby packages/circt-rb-examples/test/packet_router.rb`.
Its scoreboards track each packet by input and destination, including
cycles when a consumer refuses a transfer.

## Move an existing design

| Existing intent | Typed Ruby |
| --- | --- |
| Preserve a carry from a growing addition | `a.add_full(b)`. Plain `a + b` wraps to the wider operand. |
| Preserve sign during extension | Declare `sint(width)` and use `pad` to extend. A cast changes interpretation. |
| Infer a width from drivers | Omit the width on an internal wire or output. Give top-level inputs concrete widths. |
| Reuse an address bus across vector lengths and memory depths | Dynamic indices use the low `log2_ceil(depth)` bits. Every address selects entry zero when the depth is one. Guard out-of-range codes for other non-power-of-two depths. |
| Pick hardware with a runtime signal | Use `mux` or `when_`. Use ordinary Ruby `if` for a generator parameter. |
| Combine a default with conditional updates | Connect the default first. Later active connections take priority. |
| Keep reset and sampling explicit | Declare a `TypedRawComponent` and use `with_clock_and_reset` around state. |

Existing `CIRCT::Component` designs keep their arithmetic. Port one
generator at a time, compare boundary vectors and add a stall or reset
during the transaction. The Ruby interpreter and the compiled engines
each evaluate the design independently.

## Inspect the compiler results

In a fresh process with `require 'circt'` and the class above, inspect
`BufferedAdder.to_firrtl(parameters: {bits: 4})` and
`BufferedAdder.to_verilog(parameters: {bits: 4})`. The native builder
emits FIRRTL 7.0.0. CIRCT verifies it and lowers the design. For metadata,
`export(:hw_mlir)` retains the expressions and `export(:object_model)`
evaluates public classes using the final names of the generated hardware.

See [Chisel 7.17 compatibility](../reference/chisel-compatibility.md)
for generators, memory modes, test utilities, exports and supported targets.
