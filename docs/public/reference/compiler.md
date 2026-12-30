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
| `:ruby` | Elaborated instance | Captures its parameters and initialized memories, including those of declared children. Use `top:` to name the module or `fresh: true` to rebuild. Parameters stay fixed. |
| `:firrtl` | FIRRTL text in a Ruby string | Defaults to the declared circuit. Pass `top:` to select another public module. See [latch validation](#what-survives-lowering). |
| `:mlir` | Text or bytecode in a Ruby string | `files:` lists source paths to hash. `provenance:` carries JSON-compatible metadata. `hints:` supplies a saved operation map. |
| `:verilog`, `:systemverilog` | Source file path | `tool_args:` forwards frontend flags, `out_dir:` keeps the intermediate files and `wired_or:` declares specific resolved buses. |
| `:mixed`, `:vhdl` | Source or manifest path | Load `circt/import`. Staging processes the sources before the shared Verilog frontend. The same three options apply. |

Read saved MLIR with `File.binread`, even when it may be text. Passing a path string to `:mlir` asks the verifier to parse the path itself. For HDL dependencies and restrictions see [import and regeneration](./import.md).

Compiling an instance is equivalent to `CIRCT::Design.from_instance(instance, top_name: name)`. Load each ROM before capture. Two instances of the same class with distinct images can require separate module definitions. Recompile after changing an image. Changing a live input only requires a simulation step.

## Compile FIRRTL

Use the [source checkout](../installation/dev-environment.md) for these examples. The RubyGems release `0.1.0.pre.1` predates this frontend.

After Ruby binds the parameters, child instances and loaded memories, it emits the complete circuit as FIRRTL 5.1 with source locations. CIRCT's `firtool` infers types and widths, lowers the circuit and emits hardware MLIR. The SDK excludes separate emission files and object metadata from the execution copy. Its typed host restores properties such as register presets before `circt-opt` verifies the HW, Comb and Seq operations.

Inspect the compiler input and replay it through the same frontend. In this half adder, the XOR and AND operations drive the sum and carry in both compilations.

<!-- test:compiled -->
```ruby
require 'circt/components'

design = CIRCT.compile(CIRCT::HDL::HalfAdder, frontend: :ruby, fresh: true)
puts design.firrtl
puts design.mlir
replay = CIRCT.compile(design.firrtl, frontend: :firrtl)
raise 'Hardware changed' unless replay.bytecode == design.bytecode
```

Another frontend can supply FIRRTL directly. Pass a string or read a file with `File.read('board.fir')`. This circuit declares an eight-bit inverter with a source location on its result.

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

`Design#firrtl` retains the exact immutable circuit text for the Ruby and FIRRTL frontends. For a design loaded from hardware MLIR alone, it reconstructs FIRRTL from typed operations. This requires bound modules. An external declaration can survive in the original text, but the SDK cannot reconstruct an unbound hardware black box. Keep `design.bytecode` for the original verified operations.

### What survives lowering

- Bit vectors keep their declared widths. Signed operations use explicit casts. Overflow, large shifts and division by zero follow the [two-state Ruby rules](./ruby-dsl.md#operators-and-widths).
- Vectors, bundles and flipped fields retain their shape in FIRRTL. The simulation interface exposes individual pins such as `data_0` and `stream_ready`. Each specialized child keeps its definition.
- Clock edges, enables and reset events are distinct from power-on presets. A clocked memory read concurrent with a write sees the old word. Writable memory with initial contents requires a single write clock.
- SDK annotations carry specialized parameters, register presets and named ROMs. Replay the circuit with `CIRCT.compile` to restore them. Standalone `firtool` omits that step. The HW view shows integer parameters as unsigned bit patterns. Read the Ruby instance's `parameter_values` for signed bindings.
- The Ruby frontend recognizes level-sensitive holds such as `CIRCT::HDL::SRLatch`. To replay this FIRRTL explicitly, supply `allow_latches: true`. The compiler still checks the typed graph and rejects unrecognized feedback. Individual backends can impose further state restrictions.

When testing [regenerated Ruby](./import.md#wrapping-and-source-reuse), pass `fresh: true` on the class or instance. This rebuilds every reachable Ruby definition through FIRRTL and bypasses stored imports. Check `design.provenance` to inspect the compilation path.

## Top selection and verified views

An explicit `top:` selects an exact symbol in an imported unit. For hardware MLIR without an explicit top, the compiler removes referenced child symbols from the set of non-external definitions. Exactly one root must remain. A library can be valid for [inspection](./import.md#inspect-a-translation-unit) and have no unambiguous entry point for execution. Call `design.executable!` to catch reachable unbound external modules before building a model. A backend can still reject an unsupported operation.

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
| `firrtl` | [Input circuit or a reconstructed FIRRTL representation](#compile-firrtl). |
| `mlir`, `bytecode` | Complete unit as assembly or verified bytecode. Binary input is projected to text for `mlir`. |
| `definitions` | Definitions indexed by symbol, including independent modules. |
| `hierarchy`, `runtime_mlir` | Reachable symbols and the corresponding assembly for the selected top. |
| `interface`, `operations` | Declared ports and operations of the top definition. |
| `top`, `modules` | Typed Ruby module views for code generation and inspection. |
| `flat(prefix: '')` | Connected projection with instance paths resolved to physical names. |
| `component_names`, `source_map` | Elaboration names and per-module origin, including definitions regenerated from Ruby. |
| `provenance` | Frontend-supplied build metadata, such as the command and normalization passes. |

Pass the same design to [export](./export.md), [schematic generation](./diagrams.md) and [simulation](./simulation.md). The [class-level text exports](../introduction/migration.md#api-migration-table) include their child definitions. Use `design.top` to inspect just one module.

## Emitter contract

`CIRCT.compile` creates a compiler for one invocation. For a custom frontend, retain a `CIRCT::Compiler.new` instance and [register an emitter](../architecture/custom-frontends.md). Each name is local to the instance. Registration without a block or registration of a duplicate name raises `ArgumentError`.

The block receives the input, `top:` and the remaining keywords. A string supplies hardware MLIR assembly or bytecode. A `CIRCT::Compiler::Emission` adds `top`, `files`, `provenance` and `hints` alongside the required `mlir` string. An explicit caller selection overrides a suggested top. Every listed file must be readable when the compiler records its digest. A block can also return a verified design, for example `CIRCT.compile(text, frontend: :firrtl, top: top)` for a FIRRTL emitter. Its selected top must match the caller's request.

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
