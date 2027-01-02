---
title: "Simulation API"
tags:
  - reference
  - simulation
  - ruby
---

This page describes the ways to run a design and the methods each one offers. For a gentler start, see [Simulate a compiled circuit](../simulation/rtl-simulation.md).

Most examples here follow one byte as it passes through two registers, first in Ruby and then as a compiled model.

| Way to run it | What you give it | How to move it forward |
| --- | --- | --- |
| [Ruby component](#component-evaluation) | An object | Set its pins and call `propagate` |
| [Graph session](../simulation/interactive-graphs.md) | A component class or an elaborated graph | `poke` inputs, `step` the clock and `peek` outputs in IRB |
| [Ruby scheduler](#run-components-with-a-clock) | Several objects and clocks | `run(n)` for `n` clock cycles, or `step` to let the logic settle |
| [Compiled session](#session-methods) | A design or a saved model | `step(:clk)` for a clock cycle, or `evaluate` and `commit` separately |
| [Gate simulator](./gate-level.md) | A netlist | `evaluate` to settle, `tick` for a clock cycle |
| [Instruction simulator](#compare-hardware-with-an-emulator) | A program | `step` for one instruction |

## Ruby signals and wires

In Ruby, a **wire** carries a value with a fixed width and can tell you when the value changes. You rarely need to create one yourself, but every pin of a component is a wire. [Run the examples](../installation/getting-started.md#run-the-examples) explains how to run the code on this page.

```ruby
require 'circt/sim/ruby'

bus = CIRCT::Sim::Wire.new('data', width: 8)
events = []
bus.on_change { |value| events << value.to_s }
bus.set(0x142)
bus.set(0x42)
raise 'unexpected transition' unless events == ['01000010']
raise 'bit order' unless [bus.get, bus.bit(6), bus.bit(0)] == [66, 1, 0]
```

The wire is eight bits wide, so `0x142` is stored as `0x42`. Setting `0x42` afterwards isn't a change, and the listener runs only once.

| [Wire method](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-ruby/lib/rhdl/sim/wire.rb) | What it does |
| --- | --- |
| `set(value)` | Changes the value, keeping only the bits that fit |
| `get` | Returns the value as an integer |
| `bit(i)` | Returns one bit |
| `value` | Returns a [`SignalValue`](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-ruby/lib/rhdl/sim/signal_value.rb), which holds the value together with its width |
| `on_change { … }` | Runs a block whenever the value changes |

To connect two wires, use `CIRCT::Component.connect(source, sink)`. It copies the current value and every later change. Make sure that the widths match, and connect only one source to each destination. A connection can't be replaced later.

`SignalValue` also has two special values, `X` for unknown and `Z` for disconnected, but both turn into zero as soon as you read them as a number. The simulators work only with 0 and 1, so don't rely on these.

## Component evaluation

These methods run a [component](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-ruby/lib/rhdl/sim/component.rb) directly in Ruby.

| Method | What it does |
| --- | --- |
| `set_input(name, value)` | Sets an input |
| `propagate` | Lets the logic settle, and updates registers if the clock has just risen |
| `get_output(name)` | Returns an output as an integer, or `nil` if there is no such pin |
| `inputs`, `outputs`, `internal_signals` | The component's wires, by name |
| `in_val(name)`, `out_set(name, value)` | Read an input or set an output from inside a component you write yourself |

> [!WARNING]
> `set_input` ignores a misspelled pin name without an error, so your test runs with the old value. Use `part.inputs.fetch(:name).set(value)` if you want a mistake to stop the test.

Set all the inputs first, then call `propagate` once and read the outputs. Some small components update every time an input changes, so if you are listening to an output, you may see a temporary value between two `set_input` calls. Components with a clock, or with other components inside them, change only when you call `propagate`.

## Registers in a hierarchy

This component passes a byte through two registers, one after the other. Both share the same clock, reset and enable. Save it as `pipe.rb`.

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

When you call `propagate` on the outer component, every register and memory inside it is updated as if at the same moment:

1. All the logic settles.
2. Every register and memory works out its new value from the old ones.
3. All of them change together, and the logic settles again.

So after one clock edge, a new byte has reached the first register's output but not the second's. It takes two edges to get through.

Save the next example as `run_pipe.rb` beside `pipe.rb` and run it. It sends three bytes, then turns the enable off for one cycle.

```ruby
require_relative 'pipe'
require 'circt/sim/ruby'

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

> [!NOTE]
> If two registers have to change together, put them in one component and add that to the simulator, as here. Components that you add separately are updated one at a time, so the result can depend on their order.

The [hierarchy tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/hdl/sequential_hierarchy_spec.rb) compare this behavior on several engines.

<a id="scheduler-and-dependencies"></a>

## Run components with a clock

`CIRCT::Sim::Simulator`, used in the example above, runs several components together and drives their clocks for you. Create a clock with `CIRCT::Sim::Clock.new(name)`. It starts low, and `cycle_count` goes up each time it rises.

| [Simulator method](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-ruby/lib/rhdl/sim/simulator.rb) | What it does |
| --- | --- |
| `add_component(dut)` | Adds a component and returns it |
| `add_clock(clock)` | Adds a clock. You still have to connect it to the inputs that need it. |
| `run(n)` | Runs `n` clock cycles. All clocks run at the same rate, whatever their `period`. For different rates, set the clock levels yourself. |
| `step` | Lets the logic settle without moving the clock |
| `initialize_graph` | Works out which components depend on which. This happens automatically, so finish adding and connecting components before the first `step` or `run`. |
| `reset` | Sets the simulation time and clocks back to zero. It doesn't reset your circuit, so use the circuit's own reset pin for that. |

After each change, the simulator updates only the [components that depend on it](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-ruby/lib/rhdl/sim/dependency_graph.rb), and repeats until nothing changes. If you see a warning that this took 1,000 rounds, the circuit isn't settling. Look for logic whose output feeds back into its own input without a register, or for two sources driving one wire.

<a id="native-models-and-adapters"></a>

## Compiled engines

To run a compiled design, load the Ruby package for the engine you want. You also have to install or [build the engine itself](../installation/dev-environment.md#build-the-native-simulation-engines).

| Package | `backend:` | What it does |
| --- | --- | --- |
| `circt/sim/rust` | `:interpreter`, `:jit`, `:compiler` | The native engines. You can read internal signals and record waveforms. |
| `circt/sim/arcilator` | `:arcilator` | LLVM CIRCT's simulator. Only top-level pins from 1 to 64 bits wide. |
| `circt/sim/verilator` | `:verilator` | Simulates the exported SystemVerilog. The same limits on pins. |
| `circt/sim/gates` | See [Gate netlists and simulation](./gate-level.md#choose-a-gate-engine) | Simulates individual gates, with an API of its own |

When you build a model with one of the [native engines](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-rust/lib/rhdl/sim/rust.rb), you can pass these options.

| Option | What it does |
| --- | --- |
| `cache:` | Chooses the directory for saved models |
| `debug: true` | Saves source locations, so that a failed check can name the Ruby file and line |
| `optimize: true` | Simplifies the design before building it |

The interpreter and compiler can also create models for the browser, using the target `wasm32-unknown-unknown`. The [runtime project](https://github.com/circtio/circt-runtime/blob/main/README.md) contains the engines themselves, and [Write a simulation backend](../architecture/backend-plugins.md) explains how to add another.

<a id="save-and-replay-the-pipeline"></a>

## Save a model and run it later

Save the next two programs beside `pipe.rb`. The first compiles the pipeline and writes the location of the model to a file. Run it with `bundle exec ruby save_pipe.rb`.

<!-- test:native -->
```ruby
require_relative 'pipe'
require 'circt/sim/rust'

design = CIRCT.compile(BytePipe, frontend: :ruby, top: 'Pipeline')
model = CIRCT::Backends.default.build(
  design, backend: :interpreter, cache: 'build/models', debug: true
)
File.write('pipeline.path', File.dirname(model.path))
puts "saved #{model.backend} model #{model.model_id[0, 8]}"
```

The second runs the model. It doesn't need the Ruby class or the compiler, only the saved directory and a matching engine. Run it with `bundle exec ruby replay_pipe.rb`. It takes five cycles: one for the reset, three for the bytes and one with the enable off.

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

A model is a [whole directory](../architecture/artifacts.md), so always copy all of it. [`Model.load`](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim/lib/rhdl/sim/model.rb) checks that its files are complete and match your platform. To insist on one particular model, pass `model_id:` and `backend:`. Each session starts from the design's initial state, and nothing from an earlier run is saved.

> [!WARNING]
> Load only models you trust, because they can contain native code.

<a id="session-contract"></a>

## Session methods

[`Session.open`](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim/lib/rhdl/sim/session.rb) takes either a design together with a `backend:`, or a model that has already been built. If you give it a block, it closes the simulator for you, even after an error. Otherwise, call `close` yourself.

| Method | What it does |
| --- | --- |
| `poke(name, value)` | Sets an input. Raises `ArgumentError` if the name is unknown or belongs to an output. |
| `evaluate` | Lets the logic settle, including an asynchronous reset. The cycle count doesn't change. |
| `commit` | Applies pending clock edges, updates all registers and memories together and adds one to `cycle`, even if no clock rose |
| `step(*clocks)` | Drives the clocks low, evaluates, drives them high and commits. Clocks named in one call rise together. |
| `reset(pin, clock:, active_low: false, cycles: 1)` | Holds reset for a number of cycles, then releases it. These cycles are counted too. |
| `peek(name)` | Returns the value of a signal. Call `evaluate` or `commit` first. Only some engines let you read internal signals. |
| `expect(name, value)` | Raises an error if the value is different. The error includes the engine, cycle, clock, signal and both values, and the source location if it's known. |
| `trace { … }` | Records the block and returns a VCD waveform. Without a block, finish with `finish_trace`. |
| `checkpoint`, `restore(data)` | Save and restore the state, for backends that support it. None of the built-in ones do. |
| `capabilities` | Lists what this engine supports: `:signals`, `:internal_probes`, `:trace` or `:checkpoint` |

`poke`, `evaluate`, `commit`, `step`, `reset` and `expect` return the session, so you can chain them. Using something the engine doesn't support raises `CIRCT::Sim::Unsupported`, and using a closed session raises `IOError`.

<a id="instruction-boundaries"></a>

## Compare hardware with an emulator

For a processor, you can also compare the hardware with an emulator, which reproduces each instruction without simulating any circuits. The two are compared after every completed instruction.

This program needs the [workspace](../installation/getting-started.md#get-the-workspace). It runs two 6502 instructions on the [hardware model](./mos-6502.md) and on the workspace's [emulator](https://github.com/circtio/circt-workspace/blob/main/examples/mos6502/utilities/simulators/isa_simulator_native.rb): load `0x41` into X, then add one.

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
    puts format('PC $%04X, X $%02X', hdl.pc, hdl.x)
  end
ensure
  isa.close if isa.respond_to?(:close)
end
```

```text
PC $8002, X $41
PC $8003, X $42
```

This shows that the registers agree after each instruction. It doesn't show that the hardware read memory in the right order in between. If that matters, look at the [bus activity](../showcase/building-a-6502.md#jump-through-a-pointer) as well.

<a id="parity-and-performance"></a>

## When two engines disagree

1. Write down the random seed, parameters, reset length, clock levels and expected values, so that you can repeat the run.
2. Find the first sample that differs by running the same [test vectors](../basics/testing-with-rspec.md) on both engines.
3. Record the signals around that point, using a [probe in Ruby](./debugging.md) or a [waveform from the compiled model](../tools/debugging.md).
4. If you are comparing gates, use a [single lane](./gate-level.md#how-values-are-packed) until the results match.

To choose a faster engine, see [Simulation performance](./performance.md).
