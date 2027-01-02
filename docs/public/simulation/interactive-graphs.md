---
title: "Replay a clocked circuit in IRB"
tags:
  - simulation
  - ruby
---

Suppose a four-bit counter reports 3 after 19 clock pulses. Save the
simulation just before it wraps, then replay individual pulses to check
the transition from 15 to 0.

## Start the graph interpreter

Use the source preview in the [workspace](https://github.com/circtio/circt-workspace).
Build the local Rust library once. From the workspace root, run

```sh
bundle install
bundle exec rake 'native:build[graph]' 'native:check[graph]'
irb -Ilib -rcirct/graph_interpreter
```

The interpreter runs inside IRB and reads the same hardware graph the
frontend gives the compiler. You can run the following circuit without
installing any CIRCT tools.

## Save and replay the counter

```ruby
class Counter < CIRCT::Component
  clocked!
  output :count, uint(4)
  behavior do
    n = reg(:n, uint(4), init: 0)
    n <= n.add_wrap(1)
    count <= n
  end
end

CIRCT::GraphInterpreter.open(Counter) do |dut|
  dut.poke(:reset, 1).step
  dut.poke(:reset, 0).step(cycles: 13)
  saved = dut.snapshot
  dut.step(cycles: 6)
  p dut.peek(:count) # 3
  dut.restore(saved)
  p Array.new(6) { dut.step.peek(:count) } # [14, 15, 0, 1, 2, 3]
end
```

`poke` stages an input. `peek` settles pending inputs without advancing the
clock. `step` drives a complete clock pulse. The snapshot keeps registers,
memory, inputs and clock levels. Restore it with the same graph. Change
the counter width to five bits in both declarations and start a new
session to see why the sixth pulse now produces 19.

The block closes the simulation automatically. If you call
`CIRCT::GraphInterpreter.open` without a block, call `close` on the returned
session when finished.

## Which interpreter runs a component?

In this checkout, loading `circt` or `circt/graph_interpreter` selects
`:graph` for hardware. Components that need software callbacks to simulate
use Ruby. Missing native libraries and unsupported hardware raise an error.
To check a design against the [Ruby reference](../installation/ruby-sdk.md#install-the-standalone-interpreter),
create a second instance with `Counter.new(backend: :ruby)`. The standalone
reference works without installing Rust.

The [compiled simulator](./rtl-simulation.md) has a separate
`:interpreter` backend for compiled designs.
