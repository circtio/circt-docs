---
title: "HDL import and Ruby regeneration"
tags:
  - reference
  - compiler
  - import
  - ruby
---

Choose the API by the result you need. A typed report answers which definitions and operations the input contains. A verified design selects a top for execution. Raising converts a representable design into editable Ruby. A failure in the final conversion can leave a usable compiled design.

| Operation | Entry point | Result |
| --- | --- | --- |
| Read Verilog or SystemVerilog source | `CIRCT::Import.from_source(path, frontend: :verilog, top: name)` | Source report with definitions and parameter information |
| Read elaborated FIRRTL or CHIRRTL | `CIRCT::Import.from_firrtl(text)` or `CIRCT::Import.from_source(path, frontend: :firrtl)` | Source report for a fixed configuration |
| Inspect MLIR text or bytecode | `CIRCT::Import.from_mlir(bytes, **options)` | Report with definitions and diagnostics |
| Compile HDL | `CIRCT.compile(path, frontend: :verilog, top: name)` | Verified design |
| Select saved assembly | `CIRCT::Design.from_mlir(bytes, top: name)` | Verified design, optionally wrapped |
| Return Ruby code | `CIRCT::Raise.to_sources(design, strict: true)` | In-memory `sources`, `modules` and diagnostics |
| Write Ruby files | `CIRCT::Raise.to_dsl(design, out_dir: dir, strict: true)` | `files_written` and diagnostics |
| Load component classes | `CIRCT::Raise.to_components(design, strict: true)` | `components` keyed by symbol name, `namespace` and diagnostics |

The [compiler reference](./compiler.md#inputs) specifies the accepted inputs for each frontend. For the command line see [import modes and outputs](./export.md#import-modes-and-outputs) and the [import report](./export.md#import-report).

## Generate Ruby from source

Use the [SDK checkout](../installation/dev-environment.md) with the pinned CIRCT tools. Source imports inspect the operations before lowering to HW. They return a report with `top`, `metadata`, `diagnostics` and `sources`, a hash from module names to Ruby text. Check `success?` before using the result. Pass the report to `CIRCT::Raise.to_dsl` to write files. For execution, compile the generated classes with `fresh: true`.

### Verilog and SystemVerilog

The source importer uses Slang for declarations and expressions and CIRCT's Moore dialect for the elaborated design. Install the optional Python dependency once for this route. The FIRRTL importer, ordinary Verilog compilation and Ruby interpreter work without it.

```sh
python3 -m venv .venv-circt
.venv-circt/bin/python -m pip install pyslang==10.0.0
export CIRCT_SLANG_PYTHON="$PWD/.venv-circt/bin/python"
```

In a new shell, set `CIRCT_SLANG_PYTHON` again. Save the following module in `Echo.sv`.

```systemverilog
module Echo #(parameter WIDTH = 4) (
  input  logic [WIDTH-1:0] a,
  output logic [WIDTH-1:0] y
);
  assign y = a;
endmodule
```

```ruby
require 'circt/import'
require 'circt/raise'

report = CIRCT::Import.from_source('Echo.sv', frontend: :systemverilog,
                                    top: 'Echo', parameters: { 'WIDTH' => 7 })
abort report.diagnostics.map(&:message).join("\n") unless report.success?
p report.metadata.fetch('modules').fetch('Echo')
files = CIRCT::Raise.to_dsl(report, out_dir: 'build/echo', strict: true)
abort files.diagnostics.map(&:message).join("\n") unless files.success?
puts files.files_written
```

Pass `include_dirs: ['rtl/include']` and `defines: { 'USE_FIFO' => '1' }` for designs with headers or conditional compilation.

#### Reusable widths and signedness

Check `report.metadata.dig('modules', 'Echo', 'configuration')` before changing a parameter. A `reusable` class recomputes widths when you instantiate it. A `fixed` class represents the selected elaboration, for example one branch of a conditional `generate`. Import the original source again to change that configuration.

```systemverilog
module Mix #(parameter WIDTH = 4) (
  input signed [3:0] a,
  input [3:0] u,
  output [WIDTH-1:0] copied, mixed
);
  assign copied = a;
  assign mixed = ~a + u;
endmodule
```

With `a = 4'hf` and `u = 1`, the raised `Mix` class at `WIDTH: 9` gives `copied = 9'h1ff` and `mixed = 9'h1f1`. The copy sign-extends −1. In the sum, the unsigned `u` makes `a` zero-extend to nine bits before inversion.

A `$signed` or `$unsigned` cast keeps the width of its argument. For a four-bit `u = 7`, `$signed(u + u)` computes `4'he` first and then sign-extends it to `8'hfe` on an eight-bit output. The count in `a >>> count` keeps its full unsigned value even when it is wider than `a`.

Compare a second width against the original RTL. The [width tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/source_verilog_spec.rb) recompile with `fresh: true` and check widths up to 65 bits, including expressions with unsized literals such as `a + 1`.

#### Packed selections

For `input [3:0][7:0] lanes` holding `32'h12345678`, `lanes[1]` reads `8'h56` and `lanes[2 -: 2]` reads `16'h3456`. The range counts elements. With an ascending outer range `[0:3]`, index 1 reads `8'h34`.

[Packed reads and writes](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/source_packed_spec.rb) support variable indices and fixed-length indexed ranges. Use a procedural assignment for a dynamic destination. The importer rejects continuous assignments such as `assign y[idx] = word;` when `idx` varies at runtime. Constant indices outside the declared range also fail.

#### Two-state limits

Wait for valid outputs before comparing uninitialized registers. The importer rejects logic that depends on X or Z, even when constant folding produces a known value. For example, `1'bx === 1'bx` in a selected parameter, generate condition or range bound produces a diagnostic with a source location and no Ruby output. Uninstantiated branches are skipped.

### FIRRTL and CHIRRTL

FIRRTL from a Chisel build describes one elaboration. The generated Ruby is editable at that configuration. The report records `configuration: fixed` for each module. A source location can identify a Scala declaration, but it cannot restore a Scala generator's parameter expressions. Supply the circuit text directly or use `from_source('Pass.fir', frontend: :firrtl)`. The circuit name selects the top unless you pass `top:`.

<!-- test:compiled -->
```ruby
require 'circt/import'
require 'circt/raise'

report = CIRCT::Import.from_firrtl(<<~FIR)
  FIRRTL version 5.1.0
  circuit Pass :
    public module Pass :
      input a : UInt<7>
      output y : UInt<7>
      connect y, a
FIR
abort report.diagnostics.map(&:message).join("\n") unless report.success?
raise 'wrong configuration' unless report.metadata.dig('modules', 'Pass', 'configuration') == 'fixed'
puts report.sources.fetch('Pass')
files = CIRCT::Raise.to_dsl(report, out_dir: 'build/pass', strict: true)
abort files.diagnostics.map(&:message).join("\n") unless files.success?
```

For the corresponding commands and the JSON report, see [source import options](./export.md#import-modes-and-outputs).

## Inspect a translation unit

Load `circt/import`. `from_mlir` accepts `top: nil`, `strict: false`, `extern_modules: []`, `resolve_forward_refs: true` and `llhd_only: false` by default. Use a report when a library has independent roots or you need to diagnose an incomplete dependency graph. Run these examples with `bundle exec ruby` in the [compiler environment](../installation/dev-environment.md).

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/import'

unit = CIRCT.compile(CIRCT::HDL::Counter, frontend: :ruby, top: 'Count')
report = CIRCT::Import.from_mlir(unit.bytecode, top: 'Missing', strict: true)
raise 'missing top accepted' if report.success?
raise 'lost library' unless report.modules.map(&:name) == ['Count']
raise 'unexpected failure' unless report.diagnostics.map(&:op) == ['import.closure']
report.diagnostics.each { |item| puts item.message }
```

The module verified, so the report can list `Count` even though top selection failed. An `import.verify` error on a complete unit is fatal. Declaring external symbols cannot repair malformed assembly. An incomplete library can be inspected with known `extern_modules:`, but each reachable dependency must be bound before execution. Check `success?` and review diagnostics, the operation census and per-module results before consuming files. The compatibility reader handles historical arrow-return signatures and explicitly requested fragment cleanup.

## Source preparation

The Verilog and SystemVerilog paths elaborate the original translation unit with `circt-verilog` into Moore IR. The host passes bytecode between stages and preserves scalar declaration values and untimed constant assignments as LLHD signal initializers. After `--llhd-deseq` it follows the driver to associate the preset with the inferred register. Doing this before signal simplification preserves one-bit outputs and power-on values even when reset is tied high. Includes, generated scopes and identically named variables in separate modules retain their own source locations.

For mixed sources, use a [manifest](../synthesis/legacy-ip-integration.md) and stage VHDL through GHDL. Original Verilog line directives and GHDL statement locations supply source information. Only declared VHDL inputs can provide original locations. A statement with no origin keeps a stable `generated_vhdl/` label. Synthesized statement columns refer to generated Verilog. Relative source locations use the compiler working directory.

### Process normalization

The hardware profile models settled two-state logic. Normalization resolves signals, identifies registers, unrolls bounded loops and converts branches to multiplexers. Remaining LLHD processes match observed and previous values by SSA identity. Only registers assigned by an asynchronous reset arm get that reset. A directly sampled input captured on both edges of a clock can use two registers and a multiplexer. A redundant zero extension of an unsigned loop index can be removed when the limit fits. The trip count must still be statically provable.

Real delays, unmatched event controls and unresolved multiple drivers are errors. Pass `wired_or: ['module.bus']` only for a bus with proven wired-OR behavior, such as the sprite buses whose inactive drivers output zero in the [Game Boy](./game-boy.md). An ordinary conflicting assignment needs a design decision about priority or arbitration.

## Reset and storage semantics

| Construct | Behavior to test |
| --- | --- |
| `seq.compreg` reset | Synchronous. Check the selected value at the active edge. |
| `seq.firreg` reset | Preserves `sync` or `async`. A synchronous reset value may be an input. An asynchronous reset requires a constant. |
| Constructed array read | A dynamic index uses a balanced tree of unsigned comparisons. A 1,024-word array needs ten levels. Unused index patterns return zero for constant and variable reads. |
| `seq.firmem` with zero-cycle read | A disabled read returns zero. A settled enabled read sees the new value after a write. |
| `seq.firmem` with one-cycle read | Samples the old word on a simultaneous write. A disabled read holds the previous value. |
| `seq.firmem` write | One-cycle full-word writes work even with a declared mask width. Strict import rejects partial masks, unsupported latencies and write-through `new` semantics. |

Separate SSA results keep different memory banks distinct even when their name hints match. The [AO486 memory models](https://github.com/circtio/circt-workspace/tree/main/examples/common/memories) implement masking explicitly. A packed validity flag per word makes a cleared location read as zero. The first partial write merges against zero to avoid exposing stale bytes. The [address 253 regression](https://github.com/circtio/circt-workspace/blob/main/spec/examples/ao486/import/shared_memory_primitives_spec.rb) covers both direct import and regeneration.

In the Ruby DSL, `sequential` defaults to an asynchronous reset. Specify `reset_kind: :sync` to make the edge significant. A conditional initializer emitted alongside a reset is recognized as a duplicate only when signal, polarity, target and value agree. A conflict fails strict import because a conditional reset cannot safely become an unconditional power-on value.

## Regenerate Ruby

Load `circt/raise`. A strict failure leaves partial modules out of the supplied namespace. Check `result.success?` before reading `components`. If distinct identifiers such as `way.0` and `way_0` collapse to the same name, the `raise.name` diagnostic identifies the collision. Correct the source names or use the verified design directly.

### Round-trip a counter

Export the eight-bit library counter, reimport its Verilog and require a fresh compilation of the raised class. The first rising edge is under reset. The next two count up. Check the original and regenerated implementations against the same three expected values. Every change of clock level is followed by `propagate` so the simulator observes both halves of the cycle.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/import'
require 'circt/raise'

original = CIRCT.compile(CIRCT::HDL::Counter, frontend: :ruby, top: 'Count')
File.write('count.v', CIRCT::Codegen.verilog(original))
imported = CIRCT.compile('count.v', frontend: :verilog, top: 'Count')
result = CIRCT::Raise.to_components(imported, strict: true)
abort result.diagnostics.map(&:message).join("\n") unless result.success?
klass = result.components.fetch('Count')
fresh = klass.to_circt_design(fresh: true)
raise 'reused source' unless fresh.source_map == { 'Count' => :generated }

[CIRCT::HDL::Counter, klass].each do |part|
  dut = part.new('counter')
  { clk: 0, rst: 1, en: 1, up: 1, load: 0, d: 0 }.each do |pin, value|
    dut.set_input(pin, value)
  end
  dut.propagate
  [0, 1, 2].each do |expected|
    dut.set_input(:clk, 1)
    dut.propagate
    raise "expected #{expected}" unless dut.get_output(:q) == expected
    dut.set_input(:clk, 0)
    dut.set_input(:rst, 0)
    dut.propagate
  end
end
```

For a stronger equivalence check, compare the same vectors against [compiled sessions](./simulation.md#session-contract), including enable low, parallel load, rollover and a reset pulse between edges. The three-edge test establishes startup and count direction only.

## Wrapping and source reuse

`CIRCT::Design.from_mlir(bytes, top: 'cpu_core')` accepts a block that receives the frozen design. Return a module that instantiates the imported top. For a board with a declared `cpu` instance, the block can return `Board.build_circt_module(children: { cpu: imported.top })`. The wrapper is placed next to the selected module in its original scope, preserving input bodies, file-level aliases and enclosing attributes. The complete assembly is verified again.

A raised class can reuse its original text or bytecode via `core_mlir_path:` if the file and all reachable Ruby declarations remain unchanged. Editing a child invalidates reuse of the selected scope. Check `design.source_map` for `:source` and `:generated` entries. Use `fresh: true` on the class or instance when testing regenerated Ruby independently of the imported operations. Inspect `fresh.firrtl` and `fresh.mlir` in the counter example to compare both sides of [FIRRTL lowering](./compiler.md#compile-firrtl).

[Import API tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/api_spec.rb) · [Raising tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/raise_spec.rb) · [Fragment cleanup](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/import_cleanup_spec.rb)
