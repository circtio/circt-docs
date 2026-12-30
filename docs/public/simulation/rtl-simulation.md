---
title: "Simulate a compiled circuit"
tags:
  - simulation
  - rtl
  - ruby
---

After compiling a design, you run it through a `CIRCT::Session`. A session lets you set pins, step the clock and check outputs, and the same calls work with every engine. This level of simulation, which follows the values in registers and in the logic between them, is called **RTL** (register-transfer level) simulation.

These examples use the native interpreter, so first [set up the compiler and build the native engines](../installation/dev-environment.md#build-the-native-simulation-engines).

## Step a register

This program stores a byte, turns writes off, offers a different byte and finally resets the register while the clock is low. Save it as `step.rb` at the workspace root and run `bundle exec ruby step.rb`.

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/sim/rust'

design = CIRCT.compile(CIRCT::HDL::Register, frontend: :ruby, top: 'Reg8')
CIRCT::Session.open(design, backend: :interpreter) do |sim|
  sim.reset(:rst, clock: :clk).expect(:q, 0)
  sim.poke(:d, 42).poke(:en, 1).step(:clk).expect(:q, 42)
  sim.poke(:d, 99).poke(:en, 0).step(:clk).expect(:q, 42)
  sim.poke(:clk, 0).poke(:rst, 1).evaluate.expect(:q, 0)
  puts "#{sim.backend}: #{sim.cycle} cycles", "supports #{sim.capabilities.join(', ')}"
end
```

```text
interpreter: 3 cycles
supports signals, trace, internal_probes
```

`CIRCT::Session.open` with a block closes the simulator for you, even if a check fails. Most calls return the session, so you can chain them as shown.

The last check passes because the library register has an asynchronous reset, which works without a clock edge. The [register from the first tutorial](../installation/first-circuit.md) has a synchronous reset, so it would still hold 42 at that point.

<a id="session-operations-and-clock-phases"></a>

## Session methods

| Method | What it does |
| --- | --- |
| `poke(:d, 42)` | Set an input. Raises an error for an unknown name or an output pin. |
| `evaluate` | Let combinational logic settle, including an asynchronous reset where the engine supports it. |
| `commit` | Apply the pending clock edges: update registers and memories, settle the outputs and add one to the cycle count. |
| `peek(:q)` | Read a pin, or an internal signal if the engine supports it. |
| `expect(:q, 42)` | Check a value. If it's wrong, the error names the engine, cycle and clock. |
| `step(:clk)` | Do one full clock cycle: drive the clock low and evaluate, then drive it high and commit. |
| `step(:a_clk, :b_clk)` | Step two clocks on the same edge. Two separate calls would make one happen after the other. |
| `reset(:rst_n, clock: :clk, active_low: true, cycles: 2)` | Hold reset active for two cycles, then release it. |
| `trace { … }` | Record a waveform as a VCD string, if the engine supports it. |

`step` is enough for most tests. If you need to check something between clock edges, set the clock level yourself with `poke` and then call `evaluate` or `commit`. The cycle count goes up with every `commit`, so it counts clock cycles and not processor instructions, which often take several cycles each.

<a id="match-the-backend-to-the-test"></a><a id="move-to-another-engine"></a>

## Choose an engine

You select an engine with the `backend:` option. Load its [Ruby package](../installation/ruby-sdk.md#what-each-package-provides) and build or install the engine first.

| `backend:` | What it is | Use it to |
| --- | --- | --- |
| `:interpreter` | Native interpreter, written in Rust | Get started quickly and see internal signals |
| `:jit` | Generates machine code as it starts | Run longer tests with internal signals |
| `:compiler` | Compiles to machine code ahead of time | Run the longest tests with internal signals |
| `:arcilator` | LLVM CIRCT's own simulator | Cross-check with a separate tool, using top-level pins |
| `:verilator` | Simulates the exported SystemVerilog | Check that the exported Verilog behaves the same |

The first three can also record waveforms. `:arcilator` and `:verilator` have some limits: pins must be single signals from 1 to 64 bits wide, with names that are valid in other languages. Arcilator handles an asynchronous reset only when the design has a single clock and reset, both supplied from outside, and no memories.

Before using a waveform or an internal signal, check `sim.capabilities`. The built-in engines can't save and restore the state of a session, but a [custom backend](../architecture/backend-plugins.md) can add that.

If your design sets an initial value for a register, it is loaded once when the model is created. Reset can load a different value.

<a id="replay-full-adder-vectors-on-two-engines"></a>

## Run the same test on two engines

When the Ruby component and the compiled model give the same answers to the same inputs, you know that compilation kept the behavior. If they differ, the failing input shows you where to look.

This program checks all eight input combinations of a full adder. The Ruby component is tested first, and then the model compiled from it. Save it as `adder_engines.rb` and run `bundle exec ruby adder_engines.rb`.

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/sim/rust'
require 'circt/test'

part = CIRCT::HDL::FullAdder
cases = [0, 1].repeated_permutation(3).map do |a, b, cin|
  n = a + b + cin
  { inputs: { a: a, b: b, cin: cin },
    outputs: { sum: n & 1, cout: n >> 1 } }
end
expected = CIRCT::Test.check(part.new('adder'), cases)
design = CIRCT.compile(part, frontend: :ruby, top: 'Add')
CIRCT::Session.open(design, backend: :interpreter) do |sim|
  actual = CIRCT::Test.check(sim, cases)
  raise 'engine disagreement' unless actual == expected
end
puts "#{cases.size} cases match on both engines"
```

```text
8 cases match on both engines
```

You can work through the same cases by hand in the simulator. With all three inputs at 1, the total is 3, so both the sum and the carry are 1.

<div data-lab="adder"><a hidden href="https://circt.io/embed/v1/index.html?demo=adder&view=inspect">Open this circuit on circt.io</a></div>

To try another engine, change `backend:` and leave the test cases alone. For a circuit with a clock, the cases also need to include the clock levels, as shown in [Regression and compatibility tests](../tools/verification.md).

**Reference** · [Simulation API](../reference/simulation.md) · [Simulation performance](../reference/performance.md)
