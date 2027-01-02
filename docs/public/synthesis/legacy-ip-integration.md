---
title: "Import Verilog and VHDL"
tags:
  - synthesis
  - import
  - ruby
---

You can bring Verilog, SystemVerilog, VHDL or FIRRTL into the toolkit. Choose the route based on what you want to keep.

- **To simulate or export**, compile the hardware directly. You can then raise a supported design into Ruby classes, as shown below. Each class describes the selected configuration.
- **To edit the original structure**, [import Verilog or Chisel output before lowering](#import-parameterized-verilog-or-chisel). This can preserve simple Verilog parameters. Chisel output has already been elaborated and keeps its chosen configuration.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>HDL source</span><small>Top, includes and options</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Typed design</span><small>Verified module hierarchy</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Raised class</span><small>Editable Ruby and test vectors</small></div>
  </div>
</figure>

You need the compiler, so [set up the development environment](../installation/dev-environment.md) first.

<a id="round-trip-an-xor-gate"></a>

## Import a small module

This program writes a one-gate Verilog file, imports it, raises it to Ruby and tests all four input pairs. It creates `exclusive.v`, so run it in a directory that doesn't already have a file with that name. Save it as `round_trip_xor.rb` and run `bundle exec ruby round_trip_xor.rb`.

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
puts '4 input pairs passed'
```

```text
4 input pairs passed
```

<a id="import-a-half-adder-and-test-the-generated-ruby"></a>

## Check the generated Ruby

For a real project, look at the import report before raising, and compile the generated Ruby again afterwards. This longer example does both with a half adder. Save it as `import_half.rb` and run `bundle exec ruby import_half.rb`.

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
puts "imported #{report.modules.map(&:name).join(', ')}"
```

```text
imported Half
```

The option `fresh: true` near the end makes the compiler start again from the generated Ruby. Without it, the compiler could reuse the imported design, and you wouldn't notice a mistake in the generated class. For a design with a clock, also run the same test vectors on the original and the generated version in a [compiled simulation](../simulation/rtl-simulation.md).

## Import from the command line

The first command imports `half.v` and stops, leaving the compiler's version of it in `build/check`. The second also raises it, and writes formatted Ruby files and an import report.

```sh
bundle exec circt import --mode verilog --input half.v --top Half --out build/check --no-raise
bundle exec circt import --mode verilog --input half.v --top Half --out build/ruby --format
```

| Option | What it does |
| --- | --- |
| `--mode verilog` | Read Verilog or SystemVerilog. Use `--mode circt` for an existing MLIR file. |
| `--mlir-out` | Keep the translated MLIR |
| `--tool-arg` | Pass a setting to the Verilog translator. You can repeat it. |
| `--report` | Choose where to write the report, which is `import_report.json` by default |
| `--extern` | Declare a module whose source you don't have. This helps you find other problems, but you need a real implementation before you can simulate. |

By default, import stops at the first thing it can't translate safely.

<a id="start-from-the-original-declarations"></a>

### Import parameterized Verilog or Chisel

Two kinds of source need a different command. If your Verilog has parameters that you want to keep in the Ruby version, install the [optional Slang reader](../reference/import.md#verilog-and-systemverilog) and use `--source-aware`. If your design is written in Chisel, import the `.fir` file that Chisel generates.

```sh
bundle exec circt import --mode verilog --source-aware --input Echo.sv --top Echo \
  --parameter WIDTH=7 --out build/echo
bundle exec circt import --mode firrtl --input Top.fir --out build/top
bundle exec circt import --mode firrtl --input Top.fir --out build/compiled --no-raise
```

The first two commands write Ruby files and a report. The third skips Ruby and writes `build/compiled/Top.core.mlir`. Give each import its own directory so that the results don't mix.

In the report, `source_import.modules` lists the configuration of every module. Before you change a width in the generated Ruby, read about [signed arithmetic](../reference/import.md#which-parameters-stay-adjustable) and [selecting parts of a signal](../reference/import.md#arrays-of-bits).

<a id="stage-vhdl-and-mixed-sources"></a>

## Import VHDL or mixed projects

For VHDL, also install [GHDL](https://ghdl.github.io/ghdl/) with synthesis support. The importer uses it to translate VHDL to Verilog first.

- **Small project:** use `--mode mixed --input path/to/top.sv --top Top`. The importer looks for other source files next to the top file.
- **Larger project:** list the files in a manifest and use `--mode mixed --manifest path/to/import.yml`.

A manifest is a YAML or JSON file with version 1, a `top.name`, a `top.file` and a list of `files`. Each file can have a `path`, a `language` and a `library`. Paths are relative to the manifest. Add `include_dirs` and `defines` if your project needs them, and a `vhdl` section to set the language standard (`08` by default), work directory, analysis and synthesis arguments, or synthesis targets.

From Ruby, load `circt/import` and use the frontends `:mixed` and `:vhdl`. Pass `out_dir:` to keep the staged inputs and generated Verilog for debugging. Otherwise the compiler uses a temporary directory.

<a id="diagnose-a-failed-import"></a><a id="locate-translation-failures"></a>

## Fix a failed import

| Problem | What to do |
| --- | --- |
| It can't find a single top module | List `report.modules` and choose the exact name, including upper and lower case. |
| Missing or unresolved modules | Add the missing files or include directories, and check your `--extern` declarations. |
| Invalid hardware | Find the operation named in the error messages. |
| An operation isn't supported | See `report.op_census` and `module_diagnostics`, and check whether another engine supports it. |
| A driver or process error | The simulators use only 0 and 1 and ignore delays. Change source code that depends on real delays or on several drivers for one wire. Use `wired_or:` only for a bus that is meant to combine its drivers with OR. |
| `raise.name` | Two names became the same Ruby name. Rename one in the source, or use the imported design without raising it. |
| It behaves differently after import | Compare the starting values, the reset and the memory contents one at a time. Test reset between clock edges as well as on an edge. |

To raise a design to files from Ruby, use `CIRCT::Raise.to_sources`, which returns the source text, or `to_dsl`, which writes to a directory. Both can fail, so check `success?` and the diagnostics before using the result.

[AO486](../showcase/ao486.md) and [SPARC64](../showcase/sparc64.md) apply this process to complete processors.

**Reference** · [Importing HDL as Ruby](../reference/import.md)
