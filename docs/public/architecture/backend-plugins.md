---
title: "Write a simulation backend"
tags:
  - architecture
  - simulation
  - ruby
---

A backend prepares a design and runs it. If you have your own simulator, you can add it as a backend and use it through the normal session API, with the same tests as the built-in engines.

## Choose where to integrate

Use the Ruby registry below for an application-specific engine. To build a model directly in Rust, implement [`circt_core::Backend`](https://github.com/circtio/circt-host/blob/main/crates/circt-backends/src/model.rs) and call `Design::build_with`. The `recipe` method declares the output file, tools, options and capabilities. The `compile` method writes the output into a private build directory. The core publishes the checked model. A custom format needs its own loader.

The [Rust example](https://github.com/circtio/circt-host/blob/main/crates/circt-core/examples/compile.rs) implements a SystemVerilog exporter. To use a built-in engine from C, see [building and opening a session](https://github.com/circtio/circt-host/blob/main/test/session.c).

<a id="a-table-driven-engine"></a>

## Try a small backend

The workspace contains a [short example in Ruby](https://github.com/circtio/circt-workspace/blob/main/examples/backends/truth_table.rb). It works out the answer to every possible input in advance and stores the answers in a table, so running it only means looking up a row.

[Build the native interpreter](../installation/dev-environment.md#build-the-native-simulation-engines), which the example uses to fill its table. Save this as `table.rb` at the workspace root and run `bundle exec ruby table.rb`.

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/sim/rust'
require 'circt/test'
root = ENV.fetch('CIRCT_WORKSPACE', Dir.pwd)
require File.join(root, 'examples/backends/truth_table')

design = CIRCT.compile(CIRCT::HDL::BitwiseNot, frontend: :ruby,
                       top: 'Not3', parameters: { width: 3 })
registry = CIRCT::Backends.new
registry.register(:table, TruthTable::Builder.new, capabilities: [:signals])
vectors = 8.times.map { |a| { inputs: { a: a }, outputs: { y: 7 - a } } }

CIRCT::Session.open(design, backend: :table, registry: registry) do |sim|
  results = CIRCT::Test.check(sim, vectors)
  puts results.each_with_index.map { |row, a| "#{a}->#{row[:y]}" }.join(' ')
end
```

```text
0->7 1->6 2->5 3->4 4->3 5->2 6->1 7->0
```

A table doubles in size with every extra input bit. Three bits need eight rows and twelve bits need 4,096, which is the most this example accepts. It also accepts only one output, up to 64 bits wide, and no clock.

<a id="implement-a-builder"></a>

## Prepare a design: the builder

A backend has two parts. The first is a builder with two methods.

| Method | What it should do |
| --- | --- |
| `build(design, target:, **options)` | Reject anything you don't support, translate the design and return a model |
| `open(model)` | Start a new run with its own registers and memory |

To save models to disk, use `CIRCT::Model.build`, which stores the [information needed to recognize them later](./artifacts.md). Record your backend's name, target, version, tools, options and capabilities. When someone opens a saved model, the registry checks that it matches. If you only keep models in memory, that check is up to you.

<a id="implement-and-test-a-runtime"></a>

## Run a design: the runtime

The second part is the object that `open` returns. It needs these methods.

| Method | What it should do |
| --- | --- |
| `has_signal?`, `poke`, `peek` | Find, set and read a signal. Names arrive as strings. Refuse to set an output. |
| `evaluate` | Let the logic settle |
| `tick` | Apply the pending clock edges. Every register must use the values from before the edge. If you don't support clocks, this can do the same as `evaluate`. |
| `close` | Free any resources |

When you register the backend, list only the `targets:`, `profiles:` and `capabilities:` it really supports. The default target is the platform Ruby is running on, and the default profile is `hw-comb-seq-1`. Add recording or save-and-restore only if you implement them. Anything you leave out raises `CIRCT::Sim::Unsupported` when it's used.

Before relying on your backend, test these cases:

- the smallest and largest widths you accept
- a circuit you should reject
- two sessions open at once, with different inputs
- a model loaded from the cache
- a check that fails, to make sure that `close` still runs

[Simulate a compiled circuit](../simulation/rtl-simulation.md) describes how sessions behave for the person using your backend.

**Reference** · [Compiler API](../reference/compiler.md) · [Simulation API](../reference/simulation.md)
