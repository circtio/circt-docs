---
title: "Import and export formats"
tags:
  - reference
  - synthesis
  - ruby
---

This page covers the files you can create from a design, and the files you can turn into one. It describes the options of `circt export` and `circt import`, and the matching Ruby methods.

If you're new to this, start with a guide: [Export Verilog](../synthesis/verilog-export.md), [Import Verilog and VHDL](../synthesis/legacy-ip-integration.md) or [Gate synthesis](../synthesis/gate-synthesis.md). Everything here needs the [workspace and compiler](../installation/dev-environment.md).

<a id="verilog-export"></a>

## Export Verilog from Ruby

| You have | Use |
| --- | --- |
| A component class | `CIRCT::HDL::Register.to_verilog(top_name: 'Reg')`, which uses the default parameters |
| A component object | `CIRCT::Codegen.verilog(instance, top_name: 'Reg')`, which uses the object's own parameters |
| A design | `CIRCT::Codegen.verilog(design)`. The name was fixed when you compiled it, so a different `top_name:` raises an error. |
| MLIR text | `CIRCT::Codegen.verilog_from_mlir(text, input_format: 'mlir')`. With `split: true`, it returns one entry for each module. |

The result always includes the components inside. To write a file directly, use `CIRCT::Codegen.write_verilog(source, path: 'module.v')`. The directory has to exist already. To use another `firtool` or pass it more options, call `verilog_via_circt` or `write_verilog_via_circt` with `tool:` and `extra_args:`.

To export several classes, pass an array to `CIRCT::Codegen.export_verilog(classes)`. It returns the Verilog for each class. To write files instead, use `CIRCT::Codegen.export_to_files(classes, directory).fetch(:verilog)`. The returned hash maps each class to its path. The component library's counter goes to `counter.v` and the IP counter goes to `circt/ip/counter.v`. If two paths would coincide, the exporter raises an error before writing files.

Only [hardware blocks](./ruby-dsl.md) describe circuitry. Compiling a component that relies entirely on a Ruby callback such as `propagate` raises an error with the callback's source location.

<a id="check-parameter-binding-and-state-width"></a>

### Example: export one design in three formats

This program exports a 12-bit register as MLIR, Verilog and a gate netlist. It then checks that all twelve bits are still there.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'
require 'circt/synth'

register = CIRCT::HDL::Register.elaborate(top_name: 'Sample12', width: 12)
design = register.compile
widths = design.interface.to_h { |port| [port.name, port.width] }
raise 'width mismatch' unless widths.values_at('d', 'q') == [12, 12]

File.write('Sample12.mlir', design.mlir)
CIRCT::Codegen.write_verilog(design, path: 'Sample12.v')
ir = CIRCT::Synth::Lower.from_components(design, name: design.top_name)
File.write('Sample12.json', ir.to_json)

copy = CIRCT::Synth::IR.from_json(File.read('Sample12.json'))
outputs = copy.outputs.transform_keys(&:to_s)
raise 'truncated port' unless outputs.fetch('Sample12.q').length == 12
raise 'missing storage' unless copy.dffs.size == 12
raise 'incomplete schedule' unless copy.schedule.sort == (0...copy.gates.size).to_a
p [design.top_name, copy.dffs.size, copy.gates.size]
```

```text
["Sample12", 12, 37]
```

Open `Sample12.v` to see the result. Three things to know about the Verilog:

- A one-bit port has no range, so only `d` and `q` have `[11:0]`.
- This register resets immediately, so its `always` block lists both `posedge clk` and `posedge rst`. A synchronous reset would list only the clock.
- Module names can differ slightly from the Ruby names, because some names aren't allowed in Verilog. Copy them from the exported file, and don't remove endings such as `_fir`.

If you plan to replace existing hardware with an exported module, test the reset, the reset value and what happens while the enable is off. [Export Verilog](../synthesis/verilog-export.md) shows how.

<a id="firrtl-export"></a>

## Export FIRRTL

> [!WARNING]
> Install `circt` version `0.2.0.pre.1` and the [pinned compiler tools](../installation/dev-environment.md) to use FIRRTL.

```sh
bundle exec circt export --lang firrtl --out build/rtl --top MyCounter CIRCT::HDL::Counter
bundle exec circt export --lang firrtl --out build/rtl arithmetic/alu_16bit
bundle exec circt export --all --lang firrtl --scope lib
```

The first command writes `build/rtl/MyCounter.fir`. The file contains the circuit and everything inside it, with source locations.

To compile it again, use `CIRCT.compile(File.read('build/rtl/MyCounter.fir'), frontend: :firrtl)`. Don't pass it to `firtool` yourself, because [some details would be lost](./compiler.md#how-firrtl-represents-a-ruby-design).

<a id="single-and-batch-exports"></a>

## Export from the command line

You can export one component or many.

```sh
bundle exec circt export --lang verilog --top Count --out build/rtl sequential/counter
bundle exec circt export --all --scope lib --out build/library
```

For one component, give its [name](./cli.md#component-names), `--lang` and `--out`. The file is named after the component unless you use `--top`. For many, use `--all` with a `--scope`.

| Option | What it does |
| --- | --- |
| `--lang LANG` | `verilog` or `firrtl`. With `--all`, the default is `verilog`. |
| `--out DIR` | Chooses the output directory. With `--all`, the default is `export/verilog/` or `export/firrtl/`. |
| `--top NAME` | Names both the module and the file |
| `--all` | Exports many components at once |
| `--scope lib` | Only the component library |
| `--scope examples` | Only the CPU8 and MOS 6502 examples, if their gems are installed |
| `--scope all` | Both. This is the default for `--all`. |
| `--tool PATH`, `--tool-arg ARG` | Select `firtool` from the pinned CIRCT release or pass it an option. Verilog only. Repeat `--tool-arg` for more options. |
| `--clean` | Deletes files from the two default directories, whatever `--out` says. Add `--lang` to clean only one of them. |

If one component fails, `--all` continues with the rest, and the exit status then shows an error. In a script, export to an empty directory and check the exit status before using the files.

<a id="import-modes-and-outputs"></a>

## Import from the command line

`circt import` converts existing hardware to Ruby. Use [source-aware Verilog or FIRRTL import](./import.md#generate-ruby-from-source) to recover the circuit before lowering. For the hardware MLIR route, you can inspect the intermediate file by running two commands.

1. Convert the source to MLIR.
2. Create Ruby files from the MLIR. The options call this "raising".

These commands do that with the `Count.v` exported above. The second writes `count.rb` and a report to `build/raised/`.

```sh
bundle exec circt import --mode verilog --input build/rtl/Count.v --top Count \
  --out build/translated --no-raise
bundle exec circt import --mode circt --input build/translated/Count.core.mlir --top Count \
  --out build/raised --report build/raised/count-report.json
```

`--out` is always required. Choose the mode that matches your source.

| `--mode` | Input | What it does |
| --- | --- | --- |
| `verilog` | `--input FILE` | Converts Verilog or SystemVerilog |
| `verilog --source-aware` | `--input FILE --top NAME` | Reads the source code itself, so that [parameters can stay adjustable](./import.md#which-parameters-stay-adjustable). Needs [pyslang](./import.md#verilog-and-systemverilog). |
| `firrtl` | `--input FILE` | Converts FIRRTL or CHIRRTL |
| `mixed` | `--input FILE` or `--manifest FILE` | Converts a project that [mixes Verilog and VHDL](../synthesis/legacy-ip-integration.md#import-vhdl-or-mixed-projects). Needs GHDL. |
| `circt` | `--input FILE` | Starts from MLIR. Your file isn't changed. |

These options choose what is created.

| Option | What it does | Default |
| --- | --- | --- |
| `--top NAME` | Chooses the main module. Always give it if the file has several. | The only one that no other module uses |
| `--no-raise` | Stops after MLIR and creates no Ruby files | Creates Ruby |
| `--mlir-out FILE` | Chooses where to write the MLIR. Not available in the source-aware or `circt` modes. | `<out>/<input name>.core.mlir` |
| `--report FILE` | Chooses where to write the [report](#import-report) | `<out>/import_report.json` |
| `--format` | Formats the Ruby files with SyntaxTree. It formats the whole output directory, so use an empty one. | Off |

These control how the source is read.

| Option | What it does |
| --- | --- |
| `--include-dir DIR` | Adds a directory for include files (source-aware Verilog) |
| `--define NAME[=VALUE]` | Defines a macro, with the value 1 if you give none (source-aware Verilog) |
| `--parameter NAME=INT` | Sets a parameter of the main module (source-aware Verilog) |
| `--tool-arg ARG` | Passes an option to `circt-verilog` (ordinary Verilog and `mixed`) |
| `--extern NAME` | Says that a module is missing on purpose. You have to supply it before you can run the design. |
| `--no-strict` | Continues after some problems. Read the errors in the report if you use it. |

You can repeat each of these except `--no-strict`.

If a `mixed` import fails, look in `.mixed_import/` inside the output directory. It contains the VHDL after conversion to Verilog, which is what the error message refers to.

## Import report

An import writes a JSON report next to the Ruby files. Check both the exit status and `success` in the report. If the import fails early, there may be no report at all, and if it fails late, some Ruby files may exist even though the import didn't succeed.

| Field | What it tells you |
| --- | --- |
| `success`, `strict`, `top` | Whether it worked, how strict it was and which module was the main one |
| `module_count`, `raised_files` | How many modules were read, and which files were written |
| `extern_modules`, `stub_modules` | Modules that are missing, or were replaced by an empty one |
| `op_census` | How many operations of each kind the design has. A counter should have a register, for example. |
| `modules` | Details of each module, including its errors |
| `source_import.modules` | For source-aware and FIRRTL imports: the parameters of each module |
| `import_diagnostics`, `raise_diagnostics` | Errors from reading the source, and errors from creating Ruby |
| `artifacts`, `mixed_import` | Other files that were written |

Some of these are missing in a source-aware or FIRRTL import.

A successful import means that the conversion finished. It doesn't prove that the new hardware behaves like the original, so [test the generated Ruby](../synthesis/legacy-ip-integration.md) as well.

<a id="gate-netlist-export"></a>

## Create a netlist

`CIRCT::Synth::Lower.from_components(design, name: 'unit')` converts a design to individual gates. The result is a `CIRCT::Synth::IR`, which you can save with `to_json`. [Gate netlists and simulation](./gate-level.md) describes it in full. In short:

| Field | What it contains |
| --- | --- |
| `inputs`, `outputs` | The connection numbers for each pin, one for each bit |
| `gates` | The gates, with their inputs and output |
| `dffs`, `sr_latches` | The flip-flops and latches |
| `schedule` | The order in which to calculate the gates |
| `clock_inputs` | The connections that are clocks |
| `net_count` | The number of connections |

> [!NOTE]
> A memory that can be written becomes a flip-flop for every bit, plus the logic to select them. Check the size of your memories before converting a large design.

To save netlists while another program runs, set `RHDL_DUMP_NETLIST=1`. Each one is written to `tmp/netlists/<name>.json` in the current directory. Give every design a different `name:`, or they overwrite each other.

You can also [count the gates of the library components](./cli.md#count-or-save-gates), or [draw a netlist](./diagrams.md#work-with-a-diagram-in-ruby).

The source code is in the [exporter](https://github.com/circtio/circt-rb/blob/main/gems/circt-core/lib/rhdl/codegen.rb), the [import command](https://github.com/circtio/circt-rb/blob/main/gems/circt-cli/lib/rhdl/cli/tasks/import_task.rb) and the [netlist format](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/ir.rb).
