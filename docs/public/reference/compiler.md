---
title: "Compiler API and source maps"
tags:
  - reference
  - compiler
  - ruby
---

`CIRCT.compile(input, frontend:, top: nil, **options)` selects a frontend, verifies a hardware translation unit and returns an immutable `CIRCT::Design`. The design fixes the top module, parameters, connections and initial memory contents. A simulation session owns the changing register values. Open separate sessions to run independent tests against one design.

Load `circt/core` for the compiler and `circt/components` for the library parts used here. Follow the [compiler setup](../installation/dev-environment.md) before running the examples with `bundle exec ruby`.

## Inputs

| `frontend:` | First argument | Options and behavior |
| --- | --- | --- |
| `:ruby` | Component class | `parameters:` specializes the hardware. `top:` supplies the emitted module name. `fresh: true` rebuilds Ruby declarations. |
| `:ruby` | Elaborated instance | Captures its parameters and initialized memories, including those of declared children. Only `top:` can be overridden. |
| `:mlir` | Text or bytecode in a Ruby string | `files:` lists source paths to hash. `provenance:` carries JSON-compatible metadata. `hints:` supplies a saved operation map. |
| `:verilog`, `:systemverilog` | Source file path | `tool_args:` forwards frontend flags, `out_dir:` keeps the intermediate files and `wired_or:` declares specific resolved buses. |
| `:mixed`, `:vhdl` | Source or manifest path | Load `circt/import`. Staging processes the sources before the shared Verilog frontend. The same three options apply. |

Read saved MLIR with `File.binread`, even when it may be text. Passing a path string to `:mlir` asks the verifier to parse the path itself. For HDL dependencies and restrictions see [import and regeneration](./import.md).

Compiling an instance is equivalent to `CIRCT::Design.from_instance(instance, top_name: name)`. Load each ROM before capture. Two instances of the same class with distinct images can require separate module definitions. Recompile after changing an image. Changing a live input only requires a simulation step.

## Top selection and verified views

An explicit `top:` selects an exact symbol in an imported unit. Without one, the compiler removes referenced child symbols from the set of non-external definitions. Exactly one root must remain. A library can be valid for [inspection](./import.md#inspect-a-translation-unit) and have no unambiguous entry point for execution. Call `design.executable!` to catch reachable unbound external modules before building a model. A backend can still reject an unsupported operation.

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

| Reader | Scope |
| --- | --- |
| `mlir`, `bytecode` | Complete unit as assembly or verified bytecode. Binary input is projected to text for `mlir`. |
| `definitions` | Definitions indexed by symbol, including independent modules. |
| `hierarchy`, `runtime_mlir` | Reachable symbols and the corresponding assembly for the selected top. |
| `interface`, `operations` | Declared ports and operations of the top definition. |
| `top`, `modules` | Typed Ruby module views for code generation and inspection. |
| `flat(prefix: '')` | Connected projection with instance paths resolved to physical names. |
| `component_names`, `source_map` | Elaboration names and per-module origin, including definitions regenerated from Ruby. |
| `provenance` | Frontend-supplied build metadata, such as the command and normalization passes. |

Pass the same design to [export](./export.md), [schematic generation](./diagrams.md) and [simulation](./simulation.md). Serializing one module of a hierarchy can omit its dependencies. The [migration table](../introduction/migration.md#api-migration-table) distinguishes class-level single-module calls from full-hierarchy calls.

## Emitter contract

`CIRCT.compile` creates a compiler for one invocation. For a custom frontend, retain a `CIRCT::Compiler.new` instance and [register an emitter](../architecture/custom-frontends.md). Each name is local to the instance. Registration without a block or registration of a duplicate name raises `ArgumentError`.

The block receives the input, `top:` and the remaining keywords. A string returns assembly or bytecode. A `CIRCT::Compiler::Emission` adds `top`, `files`, `provenance` and `hints` alongside the required `mlir` string. An explicit caller selection overrides a suggested top. Every listed file must be readable when the compiler records its digest. A block may also return a verified design. Its selected top must match the caller's request.

`CIRCT::FrontendError` identifies an unknown frontend, invalid return type, mismatched cached top, attempted instance reconfiguration or failed tool invocation. Check frontend diagnostics before investigating backend errors. For incomplete libraries, use an import report to inspect definitions and diagnostics together.

## Operation source maps

`design.debug_map.resolve(signal)` looks up the source spans of a driver. A fused location can identify multiple origins. The following check follows the output of a five-bit inverter from port to operation to Ruby source and verifies that the map is still applicable after reloading bytecode.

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

Version 1 includes the top, file digests, operations and a signal index. Operation IDs have the form `module/index`. Records include kinds, operands, typed results and origins. The map fingerprint hashes verified bytecode. `design.fingerprint` also identifies the original compiler input, so text and bytecode can have different build identities.

Use the physical signal name shown by the flat projection or the schematic's `live_name`. An existing top-level input `u__y` reserves that spelling. The identically named path to port `y` of instance `u` becomes `u__y_2`, or `u__y_3` if the first suffix is already in use. Identity modules trace back to the original input driver, including forward references. A terminator's location is recorded separately and cannot rename a port.

To recover a name during [raising](./import.md#regenerate-ruby), add `'hints' => [{ 'operation' => 'Select/0', 'name' => 'selected_word' }]` to a copy of a matching map. Pass it as `hints:` with the source files to `:mlir`. The raiser accepts a single safe name for an exactly matching `comb.mux` when the digests agree. It ignores stale or conflicting hints. Hints cannot change logic.

## Model identity and compatibility

`design.model_key(backend, target: RUBY_PLATFORM, abi: 1, **options)` includes the input fingerprint, selected top, hardware profile, verifier release, backend, target, ABI and canonicalized options. Building with `debug: true` saves `sources.json` for `model.origins(signal)`. See [cache layout and reload](../architecture/artifacts.md) for the manifest and the checks performed when opening a saved model.

`design.runtime_json` and `component.to_circt_runtime_json` support older consumers. Large integers beyond 64-bit JSON capacity use decimal strings. A legacy payload can lack asynchronous reset metadata. Recompile from source before testing a reset pulse between edges. See [native format tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/ir/ir_simulator_input_format_spec.rb) and the [plan tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/ir/plan_spec.rb).

[Compiler implementation](https://github.com/circtio/circt-rb/blob/main/gems/circt-core/lib/rhdl/codegen/circt/compiler.rb) · [Design implementation](https://github.com/circtio/circt-rb/blob/main/gems/circt-core/lib/rhdl/codegen/circt/design.rb)
