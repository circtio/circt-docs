---
title: "Simulation semantics and backend APIs"
tags:
  - reference
  - simulation
  - ruby
---

A test needs a sampling point. For combinational logic, read the outputs after propagation. For a pipeline, specify the clock edges and the stage latency. For software, decide whether to compare each bus transaction or only the architectural state at an instruction boundary.

| Execution path | Input | Advance operation |
| --- | --- | --- |
| [Ruby component](#ruby-signals-and-wires) | An instance of a component class | Drive its pins and call `propagate` |
| [Ruby scheduler](#scheduler-and-dependencies) | Registered components and clocks | `step` settles, `run(n)` toggles clocks |
| [RTL session](#session-contract) | Verified design or compatible saved model | `evaluate` settles, `commit` captures edges, `step(:clk)` generates an edge |
| [Gate simulator](./gate-level.md) | One-bit netlist | `evaluate` settles, `tick` processes state in parallel lanes |
| [Instruction simulator](#instruction-boundaries) | A program, memory and CPU state | One instruction per `step` on the 6502 example |

See the [RTL guide](../simulation/rtl-simulation.md) for a single-register test. The examples here follow a byte through two registers and compare the Ruby and compiled results.

## Ruby signals and wires

[`CIRCT::Sim::SignalValue`](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/sim/signal_value.rb) holds a value and a width, defaulting to one bit. Integer construction keeps the low `width` bits, including for a negative integer. `[0]` reads the least significant bit, `to_i` returns the unsigned value and `to_s` shows the full binary word. Equality compares stored values. `zero?` recognizes integer zero and `high?` recognizes a known nonzero value.

The special markers `SignalValue::X` and `SignalValue::Z` survive indexing and display as repeated letters. Both convert to zero through `to_i`. A Ruby wire can carry such a marker, but a numeric read loses the distinction. Avoid relying on four-state propagation or electrical bus resolution.

Run the direct Ruby examples with the [SDK](../installation/ruby-sdk.md) or, from the workspace, `RHDL_MINIMAL_RUNTIME=1 ruby --disable-gems -Ilib example.rb`.

```ruby
require 'circt/dsl'

bus = CIRCT::Sim::Wire.new('data', width: 8)
events = []
bus.on_change { |value| events << value.to_s }
bus.set(0x142)
bus.set(0x42)
raise 'unexpected transition' unless events == ['01000010']
raise 'bit order' unless [bus.get, bus.bit(6), bus.bit(0)] == [66, 1, 0]
```

[`Wire#set`](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/sim/wire.rb) wraps an integer at the wire width. An existing `SignalValue` passes through unchanged, so connect matching widths. A value change calls each listener with the new object, then marks registered readers dirty. `get` returns an integer. `value` returns the object and `bit(i)` indexes it.

`CIRCT::Component.connect(source, sink)` copies the current value, attaches a listener for later changes, sets `sink.driver` and records the destination in `source.sinks`. Use one driver per sink. Replacing the `driver` field does not detach an earlier listener.

## Component evaluation

The [component base class](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/sim/component.rb) exposes `inputs`, `outputs` and `internal_signals` as hashes of wires. Symbol names match the [Ruby declarations](./ruby-dsl.md).

| Operation | Effect |
| --- | --- |
| `set_input(name, value)` | Drive an input if present. A misspelled name is silently ignored. Use `inputs.fetch(name).set(value)` for a checked write. |
| `get_output(name)` | Read an output integer or return `nil` for a missing pin. |
| `in_val(name)`, `out_set(name, value)` | Internal helpers. A missing input reads as zero. A write targets a matching output or internal signal. |
| `propagate` | Evaluate the leaf or settle and advance the hierarchy at the current clock levels. |

Many combinational leaves propagate on every changed input. Changing two pins in sequence can therefore expose an intermediate value to a listener. Clocked components and hierarchies need explicit propagation. Drive the entire stimulus before each sample.

A [behavior context](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/sim/context.rb) presents input, output and expression proxies. Combinational assignments are masked to the destination width. Reading an already assigned signal in the block can see its pending value. The context publishes each wire's final assignment on return and releases temporary proxies. Keep integers for the next test step. Clocked assignments use a shared pre-update snapshot.

## Registers in a hierarchy

Save this class as `pipe.rb`. Both registers receive the same clock, reset and enable. The first stage's output connects directly to the second stage's input.

```ruby
# pipe.rb
require 'circt/components'

class BytePipe < CIRCT::Component
  input :clk
  input :rst
  input :en
  input :d, width: 8
  output :q, width: 8
  instance :first, CIRCT::HDL::Register
  instance :second, CIRCT::HDL::Register
  %i[clk rst en].each do |pin|
    port pin => [[:first, pin], [:second, pin]]
  end
  port :d => [:first, :d]
  port [:first, :q] => [:second, :d]
  port [:second, :q] => :q
end
```

A propagation of the root first settles combinational logic and asynchronous reads. It collects pending register and memory updates throughout the hierarchy before publishing them. Each synchronous memory port responds to its own clock. A read on the same edge as a write sees the old contents. After updates the hierarchy settles again. A change in stage one can therefore reach stage two's **input** on the same edge, while stage two's **output** still holds the previous byte.

Save the next example beside `pipe.rb`. It checks the first three rising edges, then holds both registers for an extra period.

```ruby
require_relative 'pipe'

sim = CIRCT::Sim::Simulator.new
pipe = sim.add_component(BytePipe.new('pipe'))
clock = sim.add_clock(CIRCT::Sim::Clock.new('clk', period: 12))
CIRCT::Component.connect(clock, pipe.inputs.fetch(:clk))
pipe.set_input(:rst, 1)
sim.step
pipe.set_input(:rst, 0)
pipe.set_input(:en, 1)

[[45, 0], [98, 45], [30, 98]].each do |byte, expected|
  pipe.set_input(:d, byte)
  sim.run(1)
  raise "edge #{clock.cycle_count}" unless pipe.get_output(:q) == expected
end
pipe.set_input(:en, 0)
sim.run(1)
raise 'hold' unless pipe.get_output(:q) == 98
raise 'phase' unless [sim.time, clock.cycle_count, clock.get] == [4, 4, 0]
```

Register the **root** when sibling registers must sample together. Independently registered top-level components propagate one at a time. Their evaluation order can affect an edge that crosses their boundary. See the [hierarchy tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/hdl/sequential_hierarchy_spec.rb) for comparisons across engines.

## Scheduler and dependencies

`CIRCT::Sim::Clock.new(name, period: 10)` starts low. `tick` toggles the internal phase, sets the wire and increments `cycle_count` on the high half. `rising_edge?` and `falling_edge?` report agreement between that phase and the current wire level. They remain true throughout the corresponding phase. Calling `set` alone bypasses the phase and counter update.

| [Simulator](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/sim/simulator.rb) call | Scheduling effect |
| --- | --- |
| `add_component(dut)` | Register its ports with the dependency graph and attach the graph to its wires. Returns the component. |
| `add_clock(clock)` | Register the clock for automatic toggling. Connect it to the desired inputs separately. |
| `initialize_graph` | Build dependencies once and mark all components dirty. Finish registering and connecting components first. |
| `step` | Initialize the graph if needed and propagate dirty components. No clock toggle or time increment. A previously driven edge can still take effect. |
| `run(n)` | For each period, toggle all clocks, propagate, toggle all again, propagate and increment `time`. The `period` field is metadata. Use explicit clock levels for unequal rates. |
| `reset` | Zero `time` and the clock wires, mark components dirty on an initialized graph. Internal clock phase, edge counts and design state survive. Drive reset pins for a circuit reset. |

Before graph initialization, `propagate_all` polls every component until a pass leaves output values unchanged. Once initialized, the [dependency graph](https://github.com/circtio/circt-rb/blob/main/gems/circt-dsl/lib/rhdl/sim/dependency_graph.rb) tracks dirty components in a set. It follows output sinks to find readers. A pass consumes the set and schedules dependents when outputs change. Both outer loops warn at 1,000 iterations. Hierarchical stabilization separately compares output, internal and sibling-wire snapshots for up to 100 iterations per level. Investigate feedback and competing drivers if a design fails to settle.

## Native models and adapters

`require 'circt/sim'` exposes `CIRCT::Backends`, `CIRCT::Model` and `CIRCT::Session`. Loading an adapter registers its builders with `CIRCT::Backends.default`. Installing a Ruby adapter and building the corresponding native engine are separate steps. Follow [native setup](../installation/dev-environment.md#add-native-simulation).

| Adapter | Backend names | Model and capabilities |
| --- | --- | --- |
| `circt/sim/rust` | `:interpreter`, `:jit`, `:compiler` | A `model.rhdp` execution plan for one backend and target. Signal access, internal probes and VCD. |
| `circt/sim/arcilator` | `:arcilator` | A host library produced through LLVM. Scalar top-level ports from 1 to 64 bits. |
| `circt/sim/verilator` | `:verilator` | A host library built from generated SystemVerilog. Scalar top-level ports from 1 to 64 bits. |
| `circt/sim/gates` | Separate [netlist API](./gate-level.md#runtime-selection-and-inspection) | One mask per net. Independent native libraries for interpreter, JIT and compiler. |

The [native runtime](https://github.com/circtio/circt-runtime/blob/main/README.md) provides separate word-level and netlist engines. For the interpreter, build `bundle exec circt-native build rust interpreter` for RTL or `bundle exec circt-native build gates interpreter` for gates. `bundle exec rake native:build native:check` builds and checks the workspace extensions. The Ruby wrappers use Fiddle to call the libraries.

A [registry](../architecture/backend-plugins.md) checks the target and design profile before invoking a builder. The default profile is `hw-comb-seq-1`. The [native adapter](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-rust/lib/rhdl/sim/rust.rb) accepts `cache:`, `debug:` and `optimize:`. Optimization runs canonicalization and common subexpression elimination twice on a private copy. The interpreter and compiler can also build `wasm32-unknown-unknown` plans. Those need a [WebAssembly runtime](../simulation/browser-simulation.md).

## Save and replay the pipeline

Run the next two scripts with `bundle exec ruby` from the same directory as `pipe.rb`. The first needs the compiler. It creates a model directory and records its path.

<!-- test:native -->
```ruby
require_relative 'pipe'
require 'circt/sim/rust'

design = CIRCT.compile(BytePipe, frontend: :ruby, top: 'Pipeline')
model = CIRCT::Backends.default.build(
  design, backend: :interpreter, cache: 'build/models', debug: true
)
File.write('pipeline.path', File.dirname(model.path))
p [model.backend, model.model_id]
```

The replay script needs the model directory, the adapter and its matching native engine. It can run without the class definition or compiler. The reset helper consumes one commit. The fourth data step checks the disabled hold, so the session ends at cycle five.

<!-- test:native -->
```ruby
require 'circt/sim/rust'

model = CIRCT::Model.load(File.read('pipeline.path'), backend: :interpreter)
CIRCT::Session.open(model) do |sim|
  sim.reset(:rst, clock: :clk).expect(:q, 0)
  sim.poke(:en, 1)
  [[45, 0], [98, 45], [30, 98]].each do |byte, expected|
    sim.poke(:d, byte).step(:clk).expect(:q, expected)
  end
  sim.poke(:en, 0).step(:clk).expect(:q, 98)
  raise 'commit count' unless sim.cycle == 5
end
```

Preserve the complete [model directory](../architecture/artifacts.md) including its manifest and optional `sources.json`. [`Model.load`](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim/lib/rhdl/sim/model.rb) checks the manifest digest, ABI, target and file integrity. Supply `model_id:` and `backend:` to enforce expected identity. `model.verify!` rechecks the payload and any source map. Only load artifacts from trusted sources. A new session opens fresh runtime state. A saved model contains the initial design and build configuration.

## Session contract

[`Session.open`](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim/lib/rhdl/sim/session.rb) accepts a design with an explicit `backend:` or a prebuilt model whose manifest selects the backend. A prebuilt model rejects build options and a conflicting backend. The block form closes the runtime even on exceptions. Otherwise call `close` explicitly. A second close returns `false`.

| Operation | Contract |
| --- | --- |
| `poke(name, value)` | Drive an input. Names are converted to strings. Unknown signals or attempts to drive outputs raise `ArgumentError`. |
| `evaluate` | Settle current levels and supported asynchronous logic. Leaves `cycle` unchanged. |
| `commit` | Sample pending edges, commit registers and memory writes together, settle, then increment `cycle` once. The count advances even if no edge occurred. |
| `step(*clocks)` | Drive every named clock low, evaluate, drive all high, commit. At least one clock is required. Separate calls impose separate ordering points. |
| `reset(pin, clock:, active_low: false, cycles: 1)` | Assert reset for a positive number of steps, release and evaluate. `clock:` accepts a pin or array. `cycle` continues counting through reset. |
| `peek(name)` | Read the current integer value. Settle or commit first. Internal visibility depends on the engine. |
| `expect(name, value)` | Compare exactly. Failure includes the backend, commit count, clock label, signal, expected and actual values, plus available source locations. The label names the most recent `step` clocks or `manual` before any step. |
| `trace { ... }` | Clear earlier events, select signals and record evaluations and commits. Returns VCD. For unscoped capture pair `trace` with `finish_trace`. |
| `checkpoint`, `restore(data)` | Delegate to a supporting plugin. The session counter belongs to the wrapper and is independent of a runtime snapshot. |

`poke`, `evaluate`, `commit`, `step`, `reset` and a successful `expect` return the session. `capabilities` is the intersection of the registry and persisted manifest features. Check for `:signals`, `:internal_probes`, `:trace` or `:checkpoint`. Built-in model adapters do not advertise checkpoints. Unsupported features raise `CIRCT::Sim::Unsupported`. Access through a closed session raises `IOError`.

## Instruction boundaries

The [6502 harness](./mos-6502.md) advances hardware clocks until an instruction completes. The workspace [instruction simulator](https://github.com/circtio/circt-workspace/blob/main/examples/mos6502/utilities/simulators/isa_simulator_native.rb) updates CPU state instruction by instruction. It uses the native library when available and falls back to Ruby. To compare the paths from the workspace root, load X with `0x41` and increment it. The two checkpoints compare the program counter and X.

```ruby
require 'circt/examples/mos6502'
root = ENV.fetch('CIRCT_WORKSPACE', Dir.pwd)
require File.join(root, 'examples/mos6502/utilities/simulators/isa_simulator_native')

bytes = [0xa2, 0x41, 0xe8]
hdl = CIRCT::Examples::MOS6502::Harness.new
isa = CIRCT::Examples::MOS6502::ISASimulatorNative.new
begin
  hdl.load_program(bytes, 0x8000)
  isa.load_program(bytes, 0x8000)
  isa.reset
  [[0x8002, 0x41], [0x8003, 0x42]].each do |expected|
    hdl.step
    isa.step
    raise 'unexpected ISA state' unless [isa.pc, isa.x] == expected
    raise 'unexpected RTL state' unless [hdl.pc, hdl.x] == expected
    p [hdl.pc, hdl.x, hdl.clock_count]
  end
ensure
  isa.close if isa.respond_to?(:close)
end
```

The first instruction consumes two bytes and the second consumes one. Matching registers at these boundaries says nothing about the ordering of individual memory reads. Inspect the [indirect-jump bus cycles](../showcase/building-a-6502.md) when device timing matters.

## Parity and performance

For a failing test, record the seed, parameter values, reset duration, clock levels and expected pins. Find the first differing sample with [test vectors](../basics/testing-with-rspec.md). Check setup, hold and publication of each stage with [Ruby probes](./debugging.md) or a [compiled trace](../tools/debugging.md). Apply the same test to a [single gate lane](./gate-level.md#bus-values-and-lane-masks) before packing multiple inputs.

Measure model build, session startup and steady-state stepping separately. Keep trace settings constant. Native gates store an array of 64-bit lane groups per net plus storage, schedule and runtime data. Large writable memories expand into many storage bits and decoders. For long sequential workloads compare word-level engines first. For many independent vectors compare packed gate throughput, including input packing and output conversion. See [benchmark commands](./performance.md#benchmarks) and [backend costs](./performance.md#execution-backends).
