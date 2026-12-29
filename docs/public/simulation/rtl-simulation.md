---
title: "RTL simulation"
tags:
  - simulation
  - rtl
  - ruby
---

Register-transfer level (RTL) simulation tracks the values flowing through logic and the state captured on clock edges. A `CIRCT::Session` wraps one backend runtime. The same session calls can test a native interpreter, a JIT or an external RTL tool.

## Step a register

Follow [Add native simulation](../installation/dev-environment.md#add-native-simulation). Save this as `step.rb` and run `bundle exec ruby step.rb`. The test writes a byte, disables writes and presents another byte. It then checks asynchronous reset while the clock is low.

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
  p [sim.backend, sim.cycle, sim.capabilities]
end
```

The block form closes the runtime on success or failure. The library register uses the DSL's asynchronous reset default. The [synchronous example](../installation/first-circuit.md) would hold the old value through the last line of stimulus.

## Session operations and clock phases

| Session method | Effect |
| --- | --- |
| `poke(:d, 42)` | Drive a named input. Unknown signals and attempts to drive outputs fail. |
| `evaluate` | Settle combinational changes, including supported asynchronous reset behavior. |
| `commit` | Capture pending edges, commit state and memory changes, settle outputs and increment the session cycle. |
| `peek(:q)` | Read a pin or a supported internal probe. |
| `expect(:q, 42)` | Assert the value and return the session for chaining. A mismatch reports the backend, cycle and clock. |
| `step(:clk)` | Drive low and evaluate, then drive high and commit. |
| `step(:a_clk, :b_clk)` | Commit simultaneous clock edges together. Two separate calls would create two ordering points. |
| `reset(:rst_n, clock: :clk, active_low: true, cycles: 2)` | Assert for two steps, release and settle. |
| `trace { … }` | Capture a VCD string on a supporting backend. |

Use `poke` with explicit clock levels when the time between edges matters. A `commit` increments the session counter even for manually supplied pin changes. A CPU instruction can span multiple commits.

## Match the backend to the test

Load the corresponding [Ruby adapter](../installation/ruby-sdk.md) and install the engine before selecting it.

| Backend | Runtime and observations |
| --- | --- |
| `:interpreter` | Native execution plan interpreter, internal probes and VCD |
| `:jit` | Native just-in-time code generation, internal probes and VCD |
| `:compiler` | Ahead-of-time compiled plan, internal probes and VCD |
| `:arcilator` | LLVM-based shared library with scalar top ports from 1 to 64 bits |
| `:verilator` | SystemVerilog-based shared library with scalar top ports from 1 to 64 bits |

The last two adapters require portable identifiers. Arcilator's asynchronous-reset path supports a single isolated register domain with a top-level clock and reset. It rejects mixed domains and memories on that path. A reported initializer runs once on model creation. Reset may intentionally load another value.

Check `sim.capabilities` before requesting traces or internal probes. Built-in sessions have no portable checkpoint. A [plugin](../architecture/backend-plugins.md) can implement `checkpoint` and `restore`. For waveform recording and source locations, see [Debugging](../tools/debugging.md).

## Replay full-adder vectors on two engines

Drive a circuit directly in Ruby, then run the same pin-level contract against a compiled model. A mismatch tells you exactly which input exposed a problem.

A three-input full adder has eight possible input combinations. A complete test uses ordinary integer addition to predict the sum and carry. It can exercise both the original Ruby class and a model compiled from the class.

Apply three ones. The integer result is three, encoded across a low sum bit and a high carry bit.

<div data-lab="adder"></div>

The test fixture records pin names and integers. Calling `check` returns the observed outputs and raises on the first mismatch.

Set up the [native interpreter](../installation/dev-environment.md#add-native-simulation). Save `parity.rb` at the workspace root and run `bundle exec ruby parity.rb`.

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
```

The direct component uses `propagate`. The session uses `evaluate` for these combinational cases. A test with state should also record clock levels and mark active transitions with `commit: true`.

### Move to another engine

| Path | Best first test |
| --- | --- |
| Ruby reference | A truth table or small control trace |
| Interpreter, JIT or compiler | Run a common session contract and inspect internal probes |
| Arcilator or Verilator | Compare scalar top-level pins |
| Gate simulator | Pack independent inputs into lanes |
| Browser board | Follow software through I/O devices |

Use [RTL sessions](#session-operations-and-clock-phases) for edge handling, [gate simulation](gate-level-simulation.md) for the parallel form of this test and [performance tuning](performance-tuning.md) to compare runtime costs.

**Reference** · [Simulation semantics](../reference/simulation.md) · [Performance](../reference/performance.md)
