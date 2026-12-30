---
title: "Migrate from RHDL"
tags:
  - migration
  - ruby
---

This toolkit was previously called RHDL. If you have code written for RHDL, this page shows what to update. The Ruby namespace is now `CIRCT`, and compiled hardware is represented differently: `to_ir`, for example, now returns hardware MLIR text, so code that needs a typed Ruby module should call `to_circt_nodes` instead.

You will still see the old name in places. Environment variables such as `RHDL_MINIMAL_RUNTIME`, file paths such as `lib/rhdl` and the `.rhdp` file format keep it so that existing setups don't break.

<a id="workspace-and-package-compatibility"></a>

## Update your packages

If you used the `0.0.1.pre.1` verifier, update your Gemfile to the [full SDK](../installation/ruby-sdk.md) at `0.1.0.pre.1` and install matching board gems. The `rhdl` gem on RubyGems belongs to a different project, so don't install it. For source builds, use the [pinned workspace](../installation/getting-started.md#get-the-workspace) and its local Gemfile to keep all packages on compatible revisions.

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
| `to_ir` as a Ruby module | `to_circt_nodes` for the typed top module |
| Flattened IR export | `to_flat_circt_nodes` for a flattened typed module |
| `to_circt` for FIRRTL | `to_firrtl` or `to_firrtl_hierarchy` |
| Inspect a single module | `to_circt_design.top` supplies the typed top module |
| MLIR including instantiated children | `to_mlir`, `to_ir`, `to_circt`, `to_mlir_hierarchy` or `to_circt_design.mlir` |
| `collect_submodule_specs` | `design.modules` and `design.component_names` preserve parameter specializations |
| A handwritten simulator payload | `CIRCT.compile(component, frontend: :ruby)` and `CIRCT::Session.open(design, backend: :interpreter)` |
| Direct Verilog emission | `to_verilog` invokes the pinned `firtool` on the hierarchy |

In the source checkout, [FIRRTL](../reference/compiler.md#compile-firrtl) and MLIR text exports both include child definitions. The RubyGems release `0.1.0.pre.1` predates this change.

New compilation, netlist lowering and export require [the compiler installation](../installation/dev-environment.md). Apply an explicit top when a library has multiple roots. For a ROM initialized in Ruby, compile the loaded instance to capture its memory image.

<a id="replay-existing-simulation-artifacts"></a>

## Reuse existing simulation files

You can still open runtime JSON saved by older versions. Pass `input_format: :circt` to the native IR simulator for that data, or `:plan` for a binary execution plan. For new work, save the whole [model directory](../architecture/artifacts.md) with its manifest instead. It opens only with a matching runtime and target, so rebuild it if validation fails.

To confirm a migration, run the same inputs on the original Ruby component and on the new session. Compare the values before each clock edge as well as after it, because a missing clock transition can otherwise look like a broken import. See the [workspace migration table](https://github.com/circtio/circt-workspace/blob/main/CHANGELOG.md#circt-api-migration) for the original call names.

**Reference** · [Compiler API](../reference/compiler.md) · [Import and regeneration](../reference/import.md)
