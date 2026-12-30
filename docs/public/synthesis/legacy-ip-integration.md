---
title: "Import HDL and regenerate Ruby"
tags:
  - synthesis
  - import
  - ruby
---

Use an existing hardware block by importing its translation unit. A successful import gives you a verified design for simulation or export. **Raising** adds editable Ruby classes when the operations and names can be represented by the DSL. It is a separate step with separate diagnostics.

## Import a half adder and test the generated Ruby

Save this as `import_half.rb`. After [compiler setup](../installation/dev-environment.md) run `bundle exec ruby import_half.rb` in a fresh working directory with the workspace bundle. The script generates its Verilog input from the Ruby half adder.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/import'
require 'circt/raise'
require 'circt/test'

original = CIRCT.compile(CIRCT::HDL::HalfAdder, frontend: :ruby, top: 'Half')
File.write('half.v', CIRCT::Codegen.verilog(original))
design = CIRCT.compile('half.v', frontend: :systemverilog, top: 'Half')
report = CIRCT::Import.from_mlir(design.bytecode, top: 'Half', strict: true)
raise report.diagnostics.inspect unless report.success?

raised = CIRCT::Raise.to_components(design.mlir, top: 'Half', strict: true)
raise raised.diagnostics.inspect unless raised.success?
part = raised.components.fetch('Half')
vectors = [0, 1].product([0, 1]).map do |a, b|
  { inputs: { a: a, b: b }, outputs: { sum: a ^ b, cout: a & b } }
end
CIRCT::Test.check(part.new('generated'), vectors)
fresh = CIRCT.compile(part, frontend: :ruby, top: 'Generated', fresh: true)
raise 'wrong top' unless fresh.top_name == 'Generated'
p report.modules.map(&:name)
```

The final `fresh: true` asks for new elaboration from the generated Ruby. Reusing the imported bytes could conceal a problem in regeneration. Keep the same vectors for the original and regenerated [native sessions](../simulation/rtl-simulation.md).

## Import from the command line

The first command stops after translation and leaves cleaned MLIR in `build/check`. The second enables raising and formatting, producing the Ruby files and an import report.

```sh
bundle exec circt import --mode verilog --input half.v --top Half --out build/check --no-raise
bundle exec circt import --mode verilog --input half.v --top Half --out build/ruby --format
```

`--mode verilog` accepts Verilog and SystemVerilog. `--mode circt` takes an existing MLIR file. `--mlir-out` retains the Verilog translation. Repeated `--tool-arg` options pass settings to the translator. Strict mode is on by default. When raising to Ruby, inspect `import_report.json` or supply `--report` to select the report path. A declared `--extern` can help diagnose an incomplete library. Bind every dependency before execution.

### Start from the original declarations

For parameterized RTL, install [the optional Slang binding and save the Echo example](../reference/import.md#verilog-and-systemverilog). For a Chisel design, supply its elaborated `.fir` file. The following commands show each route independently.

```sh
bundle exec circt import --mode verilog --source-aware --input Echo.sv --top Echo \
  --parameter WIDTH=7 --out build/echo
bundle exec circt import --mode firrtl --input Top.fir --out build/top
bundle exec circt import --mode firrtl --input Top.fir --out build/compiled --no-raise
```

The first two commands write editable Ruby and an `import_report.json`. Check `source_import.modules` for the configuration of each definition. Before changing a width, review [signed arithmetic](../reference/import.md#reusable-widths-and-signedness) and [packed selections](../reference/import.md#packed-selections). The last command directly compiles the FIRRTL file into `build/compiled/Top.core.mlir`. Use a separate directory per import to keep results from different configurations apart.

## Stage VHDL and mixed sources

Install GHDL with synthesis support in addition to `circt-verilog`. For a simple project `--mode mixed --input path/to/top.sv --top Top` scans alongside the top source. For a larger project supply `--mode mixed --manifest path/to/import.yml`. The Ruby frontends `:mixed` and `:vhdl` use the same staged path through `require 'circt/import'`.

A version 1 YAML or JSON manifest records `top.name`, `top.file` and a nonempty `files` list. File entries can include `path`, `language` and `library`. Paths resolve relative to the manifest. Specify `include_dirs`, `defines` and the `vhdl` settings for the standard, work directory, analysis arguments, synthesis arguments and synthesis targets where needed. The default VHDL standard is `08`. The [staging implementation](https://github.com/circtio/circt-rb/blob/main/gems/circt-import/lib/rhdl/codegen/circt/mixed_sources.rb) records inputs and generated Verilog under the output directory.

## Diagnose a failed import

| Symptom | What to inspect |
| --- | --- |
| No unique root | List `report.modules`, check diagnostics and select an exact top symbol. |
| Unsupported operation | Inspect `report.op_census` and `module_diagnostics`. Check whether the backend supports that operation. |
| Driver or process error | The execution profile uses settled two-state logic. Real delays, unresolved drivers and unmatched event controls need a source-level decision. Use `wired_or:` only for buses with proven wired-OR semantics. |
| `raise.name` | Two identifiers collapse to the same Ruby name. Rename the conflicting source identifiers or keep the verified design. |
| Changed startup behavior | Compare declaration values, clocked reset and memory contents separately. Exercise a reset between edges as well as at the edge. |

For editable files, `CIRCT::Raise.to_sources` returns generated source and `to_dsl` writes to an `out_dir:`. Check success and diagnostics before using either result. [AO486](../showcase/ao486.md) and [SPARC64](../showcase/sparc64.md) show how source preparation changes with a complete imported system.

## Round-trip an XOR gate

A compiler can verify hardware that the Ruby generator cannot express directly. Keep the imported design as an independent input to simulation. Treat regeneration as a second translation with its own diagnostics and tests.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>HDL source</span><small>Top, includes and options</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Typed design</span><small>Verified module hierarchy</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Raised class</span><small>Editable Ruby and test vectors</small></div>
  </div>
</figure>

This program creates a local source file from the library, imports it and checks the resulting Ruby class on all four inputs. Use a fresh path if `exclusive.v` already exists.

Set up the [compiler environment](../installation/dev-environment.md). Save `round_trip.rb` at the workspace root and run `bundle exec ruby round_trip.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/import'
require 'circt/raise'

File.write('exclusive.v', CIRCT::HDL::XorGate.to_verilog(top_name: 'Exclusive'))
design = CIRCT.compile('exclusive.v', frontend: :verilog, top: 'Exclusive')
result = CIRCT::Raise.to_components(design.mlir, top: 'Exclusive', strict: true)
raise result.diagnostics.inspect unless result.success?

dut = result.components.fetch('Exclusive').new('xor')
[0, 1].product([0, 1]).each do |a, b|
  dut.set_input(:a0, a)
  dut.set_input(:a1, b)
  dut.propagate
  raise 'wrong XOR' unless dut.get_output(:y) == (a ^ b)
end
```

The original input reaches the generated class through the exported module. To test a further round trip, compile that class with `fresh: true` and reuse the same input pairs.

### Locate translation failures

| Failure | Next check |
| --- | --- |
| Unresolved symbols | Choose a top, include dependencies and inspect external declarations. |
| Invalid hardware | Find the offending operation in the verifier diagnostics. |
| Name collision in Ruby | Check identifiers that normalize to the same class or pin name. |
| Changed behavior | Compare reset and initialization, then replay both clock phases. |

For mixed projects the [staging guide](#stage-vhdl-and-mixed-sources) covers GHDL and manifests. The [AO486 example](../showcase/ao486.md) applies the same process to a CPU hierarchy.

**Reference** · [Import and regeneration](../reference/import.md)
