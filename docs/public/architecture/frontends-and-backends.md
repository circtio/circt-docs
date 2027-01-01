---
title: "Frontends and backends"
tags:
  - architecture
  - compiler
  - simulation
---

A **frontend** reads your input, and a **backend** runs the result. They are independent of each other, so you can simulate an imported Verilog design with the same engine and the same tests as one written in Ruby. This page lists the choices on both sides.

<a id="accepted-compiler-inputs"></a>

## Choose a frontend

Call `CIRCT.compile(input, frontend: name, top: 'Top')`. The frontend you name decides what `input` should be.

| `frontend:` | Input | What it needs, and useful options |
| --- | --- | --- |
| `:ruby` | A component class, or an object you have already set up | `circt/dsl` or `circt/components`. A class accepts `parameters:`. Use `fresh: true` to rebuild instead of reusing an earlier result. |
| [`:firrtl`](../reference/compiler.md#compile-firrtl) | FIRRTL text | `circt/core`. To read a file, pass `File.read(path)`. |
| `:mlir` | MLIR text or bytecode | `circt/core`. `files:`, `provenance:` and `hints:` help it find the original source. |
| `:verilog`, `:systemverilog` | The path of a source file | `circt/core` and `circt-verilog`. Use `out_dir:` to keep the intermediate files. |
| `:vhdl`, `:mixed` | VHDL, or a project in several languages | `circt/import`. VHDL files need GHDL. See [Import Verilog and VHDL](../synthesis/legacy-ip-integration.md). |
| [Your own](./custom-frontends.md) | Any Ruby object | A frontend you register |

To get editable Ruby from source, use [import and raising](../reference/import.md#generate-ruby-from-source) before compilation. To integrate a language independently of Ruby, use the [Rust library or C API](./custom-frontends.md#use-the-native-compiler).

<a id="simulation-targets"></a>

## Choose how to run it

| Choice | When to use it |
| --- | --- |
| [Ruby interpreter](../installation/getting-started.md) | While you are writing a component. It needs no compiler. |
| [Native interpreter](../simulation/rtl-simulation.md) | To test a compiled design and see its internal signals |
| [JIT or compiler](../simulation/performance-tuning.md) | For long runs, where faster simulation makes up for a slower start |
| [Arcilator or Verilator](../simulation/rtl-simulation.md) | To check your results with a separate simulator |
| [Gate simulator](../simulation/gate-level-simulation.md) | To test individual gates, or many inputs at once |
| [Browser simulator](../simulation/browser-simulation.md) | To run a ready-made computer without installing anything |
| [Your own backend](./backend-plugins.md) | To connect another simulator |

The `:compiler` backend is a simulator that generates native code. The [shared compiler](./compilation-pipeline.md) builds verified designs for every backend. A [saved model](./artifacts.md) can run without the original Ruby class.

<a id="inspect-available-adapters"></a>

## List the available backends

This program prints the backends that are loaded and what each can do. It needs the [workspace](../installation/dev-environment.md). Save it as `backends.rb` and run `bundle exec ruby backends.rb`.

<!-- test:compiled -->
```ruby
require 'circt/sim/rust'
require 'circt/sim/arcilator'
require 'circt/sim/verilator'

CIRCT::Backends.default.entries.each do |name, entry|
  puts "#{name}: #{entry.capabilities.join(', ')}"
end
raise 'missing interpreter adapter' unless CIRCT::Backends.default.entries.key?(:interpreter)
```

```text
interpreter: signals, trace, internal_probes
jit: signals, trace, internal_probes
compiler: signals, trace, internal_probes
arcilator: signals
verilator: signals
```

A backend appears in this list as soon as its Ruby code is loaded. To use it, you also need to install its tools or build its native library.

If you want to pass a design to someone else, choose between [Verilog](../synthesis/verilog-export.md), which works with any hardware tool, and a [saved model](./artifacts.md), which is ready to run but needs a matching system.

**Reference** · [Compiler API](../reference/compiler.md) · [Simulation API](../reference/simulation.md)
