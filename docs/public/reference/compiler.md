---
title: "Compiler API"
tags:
  - reference
  - compiler
  - ruby
---

`CIRCT.compile(input, frontend:, top: nil, **options)` turns a circuit into a `CIRCT::Design`. It accepts Ruby classes, [FIRRTL](./glossary.md#firrtl), [MLIR](./glossary.md#mlir), Verilog and VHDL. You can then simulate the design, export it or turn it into gates.

A design never changes. Its parameters, connections and starting memory contents are fixed. The values that change while a circuit runs belong to a [simulation session](./simulation.md#session-methods), so you can open several sessions on one design and they won't affect each other.

All the examples on this page need the [compiler](../installation/dev-environment.md). Run them with `bundle exec ruby`. [Run the examples](../installation/getting-started.md#run-the-examples) has the details.

## Inputs

| `frontend:` | First argument | Options and behavior |
| --- | --- | --- |
| `:ruby` | A component class | `parameters:` sets its parameters and `top:` names the module. Each call elaborates the current Ruby code. `fresh: true` also bypasses reuse of an identical compiled result. |
| `:ruby` | A definition from `MyComponent.elaborate` | Compile an existing graph without executing any generator blocks again. Parameters are fixed. |
| `:ruby` | A component object | Uses the object's parameters and the current contents of its memories. `top:` and `fresh:` work as above. |
| `:firrtl` | The FIRRTL text | `top:` selects another public module. `allow_latches: true` permits [latches](#latches). |
| `:mlir` | MLIR text or bytecode | `files:` lists source files to record. `provenance:` stores your own notes with the design. `hints:` supplies [names](#give-a-regenerated-signal-a-better-name). |
| `:verilog`, `:systemverilog` | The path of a file | `tool_args:` passes options to the importer, `out_dir:` keeps intermediate files and `wired_or:` names buses with several drivers. |
| `:mixed`, `:vhdl` | The path of a source file or manifest | The same three options. Load `circt/import` first. |

> [!NOTE]
> `:firrtl` and `:mlir` take the *contents* of a file, while the Verilog and VHDL frontends take its *path*. Read a saved design with `File.binread`, which works for both text and bytecode.

For what Verilog and VHDL support, see [Importing HDL as Ruby](./import.md).

If you compile an object, load its ROM contents first. A design keeps the contents it was compiled with, so compile again if they change. `instance.to_circt_design(top_name: name)` does the same thing.

## Compile FIRRTL

> [!WARNING]
> This needs the [workspace](../installation/dev-environment.md). The gem on RubyGems, `0.1.0.pre.1`, is older than the FIRRTL frontend and doesn't have it.

The [native compiler](../architecture/custom-frontends.md#use-the-native-compiler) translates Ruby hardware to FIRRTL 7.0.0. Existing FIRRTL inputs, including version 5.1, remain valid replay sources.

1. Ruby resolves the ports and runs each generator once per specialization to build a typed graph with source locations. The interpreter evaluates this graph directly. For compilation, the SDK sends the graph to the native builder as `circt.construction.v2`. Rust checks the wiring and emits annotated FIRRTL.
2. LLVM CIRCT's `firtool` parses the text. CIRCT passes infer the remaining types and widths and lower the circuit to hardware MLIR.
3. A worker restores details carried by annotations, such as the power-on values of registers.
4. `circt-opt` checks the result.

This example prints both forms of a half adder. It then compiles the FIRRTL again and checks that the hardware is the same.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'

design = CIRCT.compile(CIRCT::HDL::HalfAdder, frontend: :ruby, fresh: true)
raise 'Unexpected builder' unless design.provenance.fetch('construction') == 'circt.construction.v2'
puts design.firrtl
puts design.mlir
replay = CIRCT.compile(design.firrtl, frontend: :firrtl)
raise 'Hardware changed' unless replay.bytecode == design.bytecode
```

The original design records the builder that generated it. The replay records `firrtl` as its frontend and makes no claim about how the input text was built.

Use `design.hierarchy_names` to list reachable modules. `design.top_instances` maps the selected top's direct instance names to their module names. Both queries work without loading the full operation table into Ruby. Use `design.debug_map.resolve('sum')` to look up the assignment in the original Ruby source. For a flattened vector or bundle, pass the public pin name, such as `result_2` or `tx_valid`.

You can also write FIRRTL yourself, or get it from another tool such as Chisel. Pass the text as a string, or read a file with `File.read('board.fir')`. This circuit inverts eight bits. The `@[inverter.rb 8:1]` at the end is a source location, which survives compilation.

<!-- test:compiled -->
```ruby
require 'circt/core'

source = <<~FIR
  FIRRTL version 5.1.0
  circuit Invert:
    public module Invert:
      input data: UInt<8>
      output result: UInt<8>
      connect result, not(data) @[inverter.rb 8:1]
FIR

design = CIRCT.compile(source, frontend: :firrtl)
raise 'top changed' unless design.top_name == 'Invert'
raise 'source lost' unless design.debug_map.resolve(:result).any? { |span| span.file == 'inverter.rb' }
puts CIRCT::Codegen.verilog(design)
```

`design.firrtl` returns the original text for designs that came from Ruby or FIRRTL. For a design loaded from MLIR, it writes new FIRRTL from the hardware. That isn't possible if a module is missing, so save `design.bytecode` as well if you need an exact copy.

<a id="what-survives-lowering"></a>

### How FIRRTL represents a Ruby design

| Feature | In FIRRTL |
| --- | --- |
| Widths and arithmetic | Widths stay as you declared them. Overflow, large shifts and division by zero follow the [Ruby rules](./ruby-dsl.md#operators-and-widths). |
| Vectors and bundles | They stay grouped in FIRRTL, but a simulator shows one pin for each part, such as `data_0` or `stream_ready`. |
| Inner components | Each combination of a component and its parameters is a separate module. |
| Clocks and resets | A reset is separate from the value at power-on. |
| Memories | A synchronous read on the same edge as a write returns the old value. A writable memory with starting contents can have only one write clock. |
| Negative parameters | They appear as unsigned numbers. Read `parameter_values` in Ruby for the original value. |

> [!WARNING]
> Parameters, power-on values and named ROMs are stored as notes that only this toolkit understands. Compile a saved `.fir` file with `CIRCT.compile`. If you run `firtool` on it yourself, those details are lost.

### Latches

A latch keeps its value without a clock, as `CIRCT::HDL::SRLatch` does. The native builder recognizes supported latches and selects a checked lowering path. To compile their FIRRTL again, pass `allow_latches: true`. Other combinational feedback is still an error, and some simulators don't support latches.

### Compile regenerated Ruby

Classes [created from an imported design](./import.md#compile-generated-classes) remember where they came from. Pass `fresh: true` to compile their Ruby code instead of the stored original. `design.provenance` shows which one was used.

<a id="top-selection-and-verified-views"></a>

## Choose the top module

If a file contains several modules, `top:` says which one to use. Without it, the compiler looks for the one module that no other module uses, and stops with an error if there isn't exactly one. You can still [look inside](./import.md#look-inside-a-file) a file like that.

This example compiles a five-bit inverter, saves it and loads it again. `design.executable!` raises an error if a module needed by the design is missing. A simulator can still reject an operation that it doesn't support.

<!-- test:compiled -->
```ruby
require 'circt/core'
require 'circt/components'

design = CIRCT.compile(CIRCT::HDL::BitwiseNot, frontend: :ruby,
                       top: 'Invert5', parameters: { width: 5 })
design.executable!
pins = design.interface.map { |port| [port.name, port.width] }
raise 'incorrect interface' unless pins == [['a', 5], ['y', 5]]

File.binwrite('invert.mlirbc', design.bytecode)
copy = CIRCT.compile(File.binread('invert.mlirbc'), frontend: :mlir,
                     top: 'Invert5')
raise 'top changed' unless copy.top_name == design.top_name
raise 'lost definition' unless copy.hierarchy.key?('Invert5')
puts copy.mlir
```

## Read a design

A `CIRCT::Design` has these methods.

| Method | What it returns |
| --- | --- |
| `interface` | The pins of the top module |
| `operations` | The operations inside the top module |
| `top`, `modules` | Ruby objects for the top module, or for all of them |
| `hierarchy` | The modules that the top module uses, directly or indirectly |
| `definitions` | Every module in the file, used or not |
| `mlir`, `bytecode` | The whole design as MLIR text or in the compact binary form |
| `runtime_mlir` | MLIR text for only the modules in `hierarchy` |
| `firrtl` | [FIRRTL text](#compile-firrtl) |
| `flat(prefix: '')` | The design with all its modules merged into one |
| `component_names`, `source_map` | The Ruby name and the source file of each module |
| `provenance` | How the design was made, such as the command that was run |

You can pass a design to [export](./export.md), [diagrams](./diagrams.md) and [simulation](./simulation.md). Component classes also have [their own export methods](./ruby-dsl.md#compilation-and-export).

<a id="emitter-contract"></a>

## Add a frontend

To support another input language, create a `CIRCT::Compiler.new`, keep it and [register your frontend](../architecture/custom-frontends.md) on it. Your block receives the input, `top:` and any other keywords, and can return one of three things.

| Return value | When to use it |
| --- | --- |
| A string of MLIR text or bytecode | You have nothing else to report |
| A `CIRCT::Compiler::Emission` | You also want to supply `top`, `files`, `provenance` or `hints`. If the caller chose a `top:`, theirs is used. |
| A `CIRCT::Design` | You produce another format and compile it yourself, for example with `CIRCT.compile(text, frontend: :firrtl, top: top)`. Its top module must be the one the caller asked for. |

Registering a name twice, or without a block, raises `ArgumentError`.

`CIRCT::FrontendError` means that something went wrong before simulation: an unknown frontend, a return value of the wrong type, the wrong top module or a tool that failed. Read its message before looking for problems in a simulator.

<a id="operation-source-maps"></a>

## Find the source of a signal

`design.debug_map.resolve(signal)` returns the places in the source code that produce a signal. There can be more than one.

This example finds the Ruby line behind the output of a five-bit inverter. It then reloads the design and checks that the map still belongs to it.

<!-- test:compiled -->
```ruby
require 'circt/core'
require 'circt/components'

dut = CIRCT.compile(CIRCT::HDL::BitwiseNot, frontend: :ruby,
                    top: 'Invert5', parameters: { width: 5 })
map = dut.debug_map.to_h
raise 'no driver' if map.fetch('signals').fetch('y').empty?
origins = dut.debug_map.resolve('y')
raise 'no source' if origins.empty?
origins.each { |span| puts "#{span.file}:#{span.line}:#{span.column}" }

saved = CIRCT::Design.from_mlir(dut.bytecode, top: dut.top_name)
raise 'map mismatch' unless saved.debug_map.to_h.fetch('fingerprint') ==
                            map.fetch('fingerprint')
```

The map lists every operation with its inputs, results and source locations. An operation is identified by its module and position, such as `Invert5/0`. The `fingerprint` is calculated from the design, so a map can't be used with a different one by mistake. (`design.fingerprint` is something else. It also covers the original input, so it can change when the map's doesn't.)

A signal inside another component has a name made of the instance and the pin, such as `u__y` for the pin `y` of instance `u`. If that name is already taken, a number is added, as in `u__y_2`. Take names from `design.flat` or the `live_name` in a [schematic](./diagrams.md#schematic-format), and don't guess them.

### Give a regenerated signal a better name

When you [turn a design into Ruby](./import.md#create-ruby-from-a-design), signals without a name get a made-up one. You can suggest a better name for the output of a multiplexer. Take a copy of the design's map, add `'hints' => [{ 'operation' => 'Select/0', 'name' => 'selected_word' }]` and pass it as `hints:` when you compile the MLIR. A hint is ignored if the design has changed or the name conflicts with another. It can never change the logic.

<a id="model-identity-and-compatibility"></a>

## Saved models and older formats

A saved model is reused only if everything about it is the same: the design, the engine, the platform, the tool versions and the build options. `design.model_key(backend, target: RUBY_PLATFORM, abi: 1, **options)` calculates the identifier. If you build with `debug: true`, `model.origins(signal)` returns source locations. See [Compiled models and other build files](../architecture/artifacts.md).

`design.runtime_json` provides a runtime projection for selected simulators. Files made by earlier versions may not record asynchronous resets, so compile again if you rely on one. See the [native format tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/ir/ir_simulator_input_format_spec.rb) and the [plan tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/ir/plan_spec.rb).

[Compiler implementation](https://github.com/circtio/circt-rb/blob/main/gems/circt-core/lib/rhdl/codegen/circt/compiler.rb) · [Design implementation](https://github.com/circtio/circt-rb/blob/main/gems/circt-core/lib/rhdl/codegen/circt/design.rb)
