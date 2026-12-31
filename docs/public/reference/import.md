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

In a new shell, set `CIRCT_SLANG_PYTHON` again. Run the following example in an empty directory. It writes `Echo.sv`, changes the width from four to seven at import time and generates Ruby in `build/echo`.

<!-- test:compiled -->
```ruby
require 'circt/import'
require 'circt/raise'

File.write('Echo.sv', <<~SV)
  module Echo #(parameter WIDTH = 4) (
    input  logic [WIDTH-1:0] a,
    output logic [WIDTH-1:0] y
  );
    assign y = a;
  endmodule
SV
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

Check `report.metadata.dig('modules', 'Echo', 'configuration')` before changing a parameter. A `reusable` class recomputes widths when you instantiate it. Its Ruby defaults reproduce the imported instance. For example, the ao486 multiplier uses 33, 33 and 66 bits. The source defaults of 1, 1 and 2 bits remain in `declared_defaults`. Use `SimpleMult.new('product', widtha: 3, widthb: 5, widthp: 8)` to try another configuration. A `fixed` class represents the selected elaboration, for example one branch of a conditional `generate`. Import the original source again to change that configuration.

Choose the width on the Ruby class before compiling it. The emitted FIRRTL, HW MLIR and SystemVerilog represent one elaboration. A parameter annotation in that output records the selected value. Changing it in the exported file alone will leave the elaborated port widths and operations unchanged.

For fixed modules that take parameters, `fixed_reason` reports the first check that prevented the importer from generating a reusable class. Its `code` describes the constraint and `source`, `line` and `column` locate it in the imported file. For example, `bit_select` can identify `data[7]`, which would be invalid if the new width were four. `child_instance` means the importer kept an elaborated child connection. Modules with no parameters have no `fixed_reason`.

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

The importer follows local aliases such as `typedef logic [WIDTH-1:0] word_t` when a wire or variable uses that width. A `type(expr)` alias that obscures a changing range stays fixed. Packed and narrow typed parameters also stay fixed because Verilog can truncate the override. For example, assigning 9 to a three-bit width parameter selects a one-bit word. Look for `named_type` or `typed_parameter` in the module's `fixed_reason`.

An untyped parameter can also inherit the width or signedness of an override. In arithmetic, `3` and `32'd3` can produce different results when compared with a signed input. The importer keeps that specialization fixed when the inherited type changes the arithmetic. If Moore shares one module across conflicting types, the importer reports the instance and parameter. Give the parameter an explicit type in the source to make both instances use the same arithmetic. A parameter used only for word width or replication can still be reusable.

Package constants keep their own values even when a module parameter has the same name. A conditional used as a shift count keeps the wider of its two value operands.

A wire declaration such as `wire [3:0] q = (a << 2) >> 1;` uses at least four bits for the shifts, even when `a` shrinks to two bits. Block-local words declared as `logic [WIDTH-1:0]` also follow a new width, including standalone increments and decrements. A derived local range such as `[WIDTH:0]` keeps the class fixed with `derived_dimension`.

Look for `case_width` when a `case` selector or label uses a changing width. For example, the label `'1` matches 15 in a four-bit comparison and 255 in an eight-bit comparison. The importer fixes that class at its elaborated width. A scalar selector can still choose between words of adjustable width.

Compare a second width against the original RTL. The [width tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/source_verilog_spec.rb) recompile with `fresh: true` and check widths up to 65 bits, including expressions with unsized literals such as `a + 1`.

#### Passing a width to a child

For a wrapper that connects entire words, the importer can preserve a direct parameter override. For example, `Leaf #(.N(WIDTH)) u(.d(x), .q(y));` becomes `instance :u, Leaf, N: :WIDTH`. Changing `WIDTH` then resizes both the wrapper and the leaf. The [wrapper tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/source_wrapper_spec.rb) check named and positional overrides and repeat the comparison with the original SystemVerilog at 1, 5 and 67 bits.

This case requires one untyped width parameter on each side, a reusable leaf, whole words with matching ranges, and scalar controls. A computed override such as `WIDTH + 1`, a partial connection or a conditional instance keeps the wrapper fixed. Its `fixed_reason` entry gives the first constraint and source location.

#### Packed selections

For `input [3:0][7:0] lanes` holding `32'h12345678`, `lanes[1]` reads `8'h56` and `lanes[2 -: 2]` reads `16'h3456`. The range counts elements. With an ascending outer range `[0:3]`, index 1 reads `8'h34`.

[Packed reads and writes](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/source_packed_spec.rb) support variable indices and fixed-length indexed ranges. Use a procedural assignment for a dynamic destination. The importer rejects continuous assignments such as `assign y[idx] = word;` when `idx` varies at runtime. Constant indices outside the declared range also fail.

#### Two-state limits

Wait for valid outputs before comparing uninitialized registers. The importer rejects logic that depends on X or Z, even when constant folding produces a known value. For example, `1'bx === 1'bx` in a selected parameter, generate condition or range bound produces a diagnostic with a source location and no Ruby output. Uninstantiated branches are skipped.

For `casez` and `casex`, fixed-width literal patterns can contain wildcard positions. The importer builds a mask for each arm and preserves priority. A `?` in a pattern can mean “ignore this bit.” A runtime selector, data value or output that depends on unknown or high-impedance behavior is unsupported. An X bit in a `casez` pattern is also an error.

#### Clock phases and memories

Use `always_comb` or `always @*` for combinational logic. An explicit sensitivity list must cover every signal and slice used by the result, including reads through functions and blocking temporaries. For example, `always @(clk) q = d;` samples only when the clock changes. The importer rejects this spelling because turning it into a wire would make `q` track `d` between edges.

A static initializer inside a recurring process runs once in SystemVerilog. The importer rejects this form. Move the variable to module scope for persistent storage, or use an automatic temporary for a fresh value on each invocation.

Use `always_latch` for an intentional transparent hold. The report lists the signal in `level_sensitive` and `startup_unknown`. Test the transparent phase first and then vary the input with the latch closed. Partial latch writes, latch initializers and incomplete assignments in ordinary combinational blocks are rejected. The FIRRTL validator checks the local feedback and the combinational paths through child ports. A synchronous memory read breaks such a path, while an asynchronous read can carry feedback.

A blocking memory write can supply a later read of the same word in the same process. When two guards match, the later blocking write wins. Nonblocking writes commit at the edge. An explicit zero-filled power-up image is preserved even when the Ruby interpreter would otherwise show the same zeros. See the [eight-core OpenSPARC T1 example](../showcase/open-sparc-t1.md) for a register-window transfer that needs this ordering.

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

## How much of a design stays parameterized?

The [workspace verifier](https://github.com/circtio/circt-workspace/blob/main/packages/circt-workspace/verify_imports.rb) regenerates the Verilog examples, compares every file and reports the following counts. The first four columns after the project name count generated Ruby classes. One source definition can produce several width specializations. The last column counts parameterized Verilog definitions that yielded at least one reusable class. W1 includes S1, so the rows overlap.

| Project | Reusable widths | Fixed parameters | No parameters | Total classes | Reusable definitions |
| --- | ---: | ---: | ---: | ---: | ---: |
| [ao486](../showcase/ao486.md) | 1 | 8 | 45 | 54 | 1 of 4 |
| [SPARC64 S1](../showcase/sparc64.md) | 264 | 12 | 214 | 490 | 17 of 26 |
| [SPARC64 W1](../showcase/sparc64.md) | 264 | 14 | 215 | 493 | 17 of 28 |
| [OpenSPARC T1](../showcase/open-sparc-t1.md) | 474 | 83 | 812 | 1,369 | 26 of 86 |

Read the counts and the reasons for fixed configurations from the workspace root. This takes plain Ruby. Append `ao486`, `s1_top`, `W1` or `OpenSPARCT1` to select a project.

```sh
ruby --disable-gems packages/circt-workspace/verify_imports.rb --report
```

This reads the checked-in reports. To rerun the importer and check every generated file, use `bundle exec ruby packages/circt-workspace/verify_imports.rb` with the reference submodules and import tools installed.

All three groups have editable Ruby logic. The report marks classes without parameters as `fixed` too. The table counts them separately when `parameters` is empty.

The ao486 multiplier accepts independent operand and product widths. Its FIFO and RAM models keep the parameters used by the CPU. On T1, the 26 reusable definitions account for 55,787 instances. Child connections that the importer cannot resize safely account for 68 of its 83 classes with fixed parameters. The verifier groups the remaining cases by the first limiting construct. To see which classes have fixed parameters and why, read the checked-in report from the workspace root. This command only needs Ruby.

```sh
ruby --disable-gems -rjson - examples/ao486/raised/import_report.json <<'RUBY'
report = JSON.parse(File.read(ARGV.fetch(0)))
report.fetch('source_import', report).fetch('modules').each do |name, info|
  reason = info['fixed_reason']
  next unless reason
  puts [name, reason.fetch('code'), reason.fetch('source'), reason.fetch('line')].join(' ')
end
RUBY
```

For ao486, two FIFO classes point to a child connection on line 82 of `common/simple_fifo_mlab.v`. Six RAM classes point to subroutines in `models/altdpram.v` and `models/altsyncram.v`. Each `fixed_reason` gives the first limitation the importer encountered in the staged RTL.

[Berkeley riscv-mini](../showcase/riscv-mini.md) starts with Chisel FIRRTL. The area and simple configurations each produce eight fixed classes. Each configuration runs 41 upstream programs against the corresponding Chisel RTL. To change a Scala generator option, elaborate Chisel again and reimport the new FIRRTL.

The [Game Boy MiSTer importer](./game-boy.md) stages mixed Verilog and VHDL and raises an elaborated Core MLIR design. Its generated Ruby represents the selected configuration. That route does not recover the original HDL parameter interfaces, so the table excludes it.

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
