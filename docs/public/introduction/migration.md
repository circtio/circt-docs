---
title: "Migrate from RHDL"
tags:
  - migration
  - ruby
---

Hardware written with the RHDL component syntax can keep its declarations,
parameters, behaviors, sequential blocks and connections. For new work, use
`CIRCT::Component`. Add [types](../reference/ruby-dsl.md#optional-types)
to individual declarations as you need them.

Tools that generate, inspect or run designs should use the current APIs
below. Rebuild compiled models and the native host together. Internal
signal names and serialized representations may change.

<a id="workspace-and-package-compatibility"></a>

## Update your packages

Update your Gemfile to the [full SDK](../installation/ruby-sdk.md) at `0.2.0.pre.1` and install matching board gems. If you used `circt-dsl` for simulation in `0.1.0.pre.1`, add `gem 'circt-sim-ruby', '0.2.0.pre.1'`. The full SDK already includes the simulator.

The `rhdl` gem on RubyGems belongs to a different project, so don't install it. For source builds, use the [pinned workspace](../installation/getting-started.md#get-the-workspace) and its local Gemfile to keep all packages on compatible revisions.

`require 'rhdl'` still works for existing code. In new code, load only what you need: `circt/dsl` to write components, `circt/components` for the component library, or a single board such as `circt/examples/cpu8`. The [Ruby SDK page](../installation/ruby-sdk.md#what-each-package-provides) lists every entry point.

Before changing any compilation code, run this short check with the Ruby interpreter.

```ruby
require 'circt/components'

adder = CIRCT::HDL::HalfAdder.new('sum')
adder.set_input(:a, 1)
adder.set_input(:b, 1)
adder.propagate
raise 'wrong sum' unless [adder.get_output(:cout), adder.get_output(:sum)] == [1, 0]
puts '1 + 1 = 10 in binary'
```

```text
1 + 1 = 10 in binary
```

It checks both output bits, so it would also catch a swapped sum and carry.

<a id="api-migration-table"></a>

## Replace old API names

| Earlier use | Current API |
| --- | --- |
| Inspect a component before compilation | `definition = MyComponent.elaborate`, then `definition.ports` and `definition.items` |
| Inspect a compiled module | `design = definition.compile`, then `design.top` |
| Inspect a flattened module | `design.flat` |
| FIRRTL and hardware MLIR | `design.firrtl` and `design.mlir` |
| Inspect child specializations | `design.hierarchy_names` and `design.component_names` |
| Run the Ruby interpreter | `MyComponent.from_definition(definition)` with `circt-sim-ruby` installed |
| Run compiled hardware | `CIRCT::Session.open(design, backend: :interpreter)` |
| Export SystemVerilog | `CIRCT::Codegen.verilog(design)` |
| Export a selection of generators | `CIRCT::Codegen.export_to_files(classes, directory)` or [the CLI catalog](../reference/export.md#single-and-batch-exports) |

In `0.2.0.pre.1`, [FIRRTL](../reference/compiler.md#compile-firrtl) and MLIR text exports both include child definitions.

New compilation, netlist lowering and export require [the compiler installation](../installation/dev-environment.md). Apply an explicit top when a library has multiple roots. For a ROM initialized in Ruby, compile the loaded instance to capture its memory image.

<a id="replay-existing-simulation-artifacts"></a>

## Reuse existing simulation files

Save the [model directory](../architecture/artifacts.md) with its manifest. Open it with a matching runtime and target. Recompile from source if validation fails.

To confirm a migration, run the same inputs on the original Ruby component and on the new session. Compare the values before each clock edge as well as after it, because a missing clock transition can otherwise look like a broken import. See the [workspace migration table](https://github.com/circtio/circt-workspace/blob/main/CHANGELOG.md#circt-api-migration) for the original call names.

**Reference** · [Compiler API](../reference/compiler.md) · [Import and regeneration](../reference/import.md)
