---
title: "Verilog exchange and gate netlists"
tags:
  - reference
  - synthesis
  - ruby
---

A verified design fixes the top symbol, parameters and child definitions. Keep that design when you need to produce both Verilog for another tool and a gate netlist for simulation. They use different lowering paths and preserve different information.

## Verilog export

The compiler can translate ports, wires, child instances, memories, `behavior` expressions and `sequential` state described in the [Ruby DSL](./ruby-dsl.md). A Ruby `propagate` method alone implements reference simulation behavior. Express the circuit in the DSL before exporting it. File operations, a host peripheral and other state outside the design stay in the host program.

| Input | Export contract |
| --- | --- |
| Component class | `CIRCT::HDL::Register.to_verilog(top_name: 'Reg')` uses class defaults. `to_mlir` and `to_ir` include child definitions. Inspect `design.top` for a single module. |
| Initialized instance | `CIRCT::Codegen.verilog(instance, top_name: 'Reg')` elaborates the selected instance parameters. |
| `CIRCT::Design` | `CIRCT::Codegen.verilog(design)` uses its full translation unit. Passing a different `top_name:` raises an error. Choose the symbol when compiling. |
| MLIR text | `CIRCT::Codegen.verilog_from_mlir(text, input_format: 'mlir')` verifies the unit and runs `firtool`. With `split: true` it returns a hash keyed by each emitted `.sv` file's basename without its extension. |

`CIRCT::Codegen.write_verilog(source, path: 'module.v')` writes the result directly. Create parent directories first. To select the tool path or pass additional arguments, use `verilog_via_circt` or `write_verilog_via_circt` with `tool:` and `extra_args:`. The exporter checks for the pinned `firtool`.

### Check parameter binding and state width

This test exports the same 12-bit register twice and checks the state width on the gate side. Run it as a Ruby script with the [workspace bundle and compiler](../installation/dev-environment.md). It requires no simulation engine.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'
require 'circt/synth'

register = CIRCT::HDL::Register.new('sample', width: 12)
design = CIRCT.compile(register, frontend: :ruby, top: 'Sample12')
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

Inspect `Sample12.v` for `[11:0]` on `d` and `q`. Width-one ports are scalars. The generated event control contains both `posedge clk` and `posedge rst` because this register has asynchronous reset. A synchronous reset is sampled on the clock edge. Verify reset assertion between edges, the reset value and the hold behavior with enable low before integrating a replacement. The [Verilog export guide](../synthesis/verilog-export.md) includes test vectors for a synchronous register.

The compiler escapes MLIR identifiers and `firtool` chooses legal output names. Use the final module header to bind ports. Keep suffixes such as `_fir` intact since they can belong to user-defined identifiers. In the JSON artifact, port names are qualified by the top. Reloading JSON can turn the Ruby hash keys into symbols, which is why the test normalizes them before lookup.

## FIRRTL export

Use the [source checkout](../installation/dev-environment.md) with the pinned CIRCT tools. RubyGems version `0.1.0.pre.1` predates FIRRTL export. The CLI compiles a Ruby component afresh and saves the exact [FIRRTL input](./compiler.md#compile-firrtl), including child definitions, specialized bindings and source locations.

```sh
bundle exec circt export --lang firrtl --out build/rtl --top MyCounter CIRCT::HDL::Counter
bundle exec circt export --lang firrtl --out build/rtl arithmetic/alu_16bit
bundle exec circt export --all --lang firrtl --scope lib
```

The first command produces `build/rtl/MyCounter.fir`. The second retains the catalog entry's 16-bit ports. To replay a file with SDK annotations for presets and ROMs, use `CIRCT.compile(File.read('build/rtl/MyCounter.fir'), frontend: :firrtl)`. Its `top_name` is `MyCounter`.

## Single and batch exports

`circt export` takes one [component reference](./cli.md#component-references) with `--lang verilog` or `--lang firrtl` and a required `--out DIR`. The workspace alias `rhdl export` accepts the same options. The destination filename defaults to the underscored basename of the reference. `--top NAME` explicitly sets both the module symbol and the filename stem. The batch mode takes a scope and uses the catalog's relative paths.

```sh
bundle exec circt export --lang verilog --top Count --out build/rtl sequential/counter
bundle exec circt export --all --scope lib --out build/library
```

| Option | Effect |
| --- | --- |
| `--all` | Export the selected components. Batches default to Verilog. `--out DIR` relocates the batch. |
| `--lang LANG` | `verilog` writes `.v` files under `export/verilog/`. `firrtl` writes `.fir` files under `export/firrtl/`. |
| `--scope lib` | Select library components. The example CPU is in the examples scope. |
| `--scope examples` | Select available CPU8 and MOS 6502 classes. Requires `circt-cpu8` or `circt-mos6502`. |
| `--scope all` | Default batch scope. Includes the library and installed examples from this list. |
| `--tool PATH` | Verilog only. Select a `firtool` executable, defaulting to `firtool` on the tool path. |
| `--tool-arg ARG` | Verilog only. Forward one additional exporter argument. Repeat for more arguments. |
| `--clean` | Remove matching files from both default export trees. Supply `--lang` to limit cleanup to one format. The command uses the configured trees even if you pass `--out`. |

Both formats require the pinned tools. If one component fails, a batch continues, prints a summary and exits with a nonzero status. Successful files remain on disk. In a build pipeline use a fresh directory, require a successful exit and verify the expected modules before consuming it.

## Import modes and outputs

The reverse path translates source into CIRCT MLIR. **Raising** reconstructs Ruby hardware definitions from that MLIR. Use two invocations to inspect the exact unit that will be raised. The following commands use `Count.v` from the single export above.

```sh
bundle exec circt import --mode verilog --input build/rtl/Count.v --top Count \
  --out build/translated --no-raise
bundle exec circt import --mode circt --input build/translated/Count.core.mlir --top Count \
  --out build/raised --report build/raised/count-report.json
```

The first invocation ends after translation and cleanup. The second emits `count.rb` and the requested report under `build/raised/`. Use `--out` in every mode, even for a validation pass.

| Mode | Required source | Processing |
| --- | --- | --- |
| `verilog` | `--input FILE` | Run `circt-verilog` on Verilog or SystemVerilog. The default intermediate path is `<out>/<input-stem>.core.mlir`. |
| `verilog --source-aware` | `--input FILE --top NAME` | Read Verilog or SystemVerilog declarations and the Moore elaboration. Generate Ruby and a source report. Requires [pyslang 10.0.0](./import.md#verilog-and-systemverilog). |
| `firrtl` | `--input FILE` with FIRRTL or CHIRRTL text | Generate Ruby for the elaborated configuration. With `--no-raise`, compile directly to `<out>/<input-stem>.core.mlir`. |
| `mixed` | `--input FILE` for a top source or `--manifest FILE` for a project | Stage a Verilog entry point with [GHDL and a versioned manifest](../synthesis/legacy-ip-integration.md#stage-vhdl-and-mixed-sources). Translate that entry point. The intermediate stem defaults to the resolved top or entry filename. |
| `circt` | `--input FILE` containing MLIR | Read the unit directly. When raising requires cleanup, the importer puts a normalized copy under the output directory and preserves the input. |

| Flag | Behavior |
| --- | --- |
| `--top NAME` | Select the root for translation, verification and raising. Specify it when several definitions could be roots. |
| `--source-aware` | Select the source importer in Verilog mode. FIRRTL mode uses it by default. |
| `--include-dir DIR`, `--define NAME[=VALUE]`, `--parameter NAME=INT` | Repeat these to pass source-aware Verilog include paths, macros and integer parameter values. A macro without a value defaults to `1`. |
| `--mlir-out FILE` | Override the intermediate path in ordinary Verilog, mixed or FIRRTL `--no-raise` mode. |
| `--tool-arg ARG` | Pass one option to `circt-verilog` in ordinary Verilog or mixed mode. Source importers reject raw tool arguments. Repeat for additional options. Import selects the translator automatically. |
| `--strict`, `--no-strict` | Strict import and raising checks are enabled by default. Inspect the diagnostic lists when relaxing checks. |
| `--extern NAME` | Declare an unresolved external module to the importer. Repeat for each external dependency. Supply a concrete implementation before running the resulting system. |
| `--raise`, `--no-raise` | Raising is on by default. Disabling it skips Ruby generation and formatting. Only source-aware Verilog still writes the JSON report. In `circt` mode this reads and validates the input in place. |
| `--format`, `--no-format` | Optionally run SyntaxTree on the raised output directory. Default off. Use a dedicated directory. |
| `--report FILE` | Override `<out>/import_report.json` for a raising pass. |

In mixed mode, inspect the staged files in `.mixed_import/` before tracing an error back to its source. During a raising pass the importer also emits `<base>.firtool.v` and `<base>.normalized.v` there. The normalized file is currently a copy of the exporter result.

## Import report

Source-aware Verilog and FIRRTL raising write `success`, `strict`, `top`, `module_count`, `raised_files`, `import_diagnostics` and `raise_diagnostics`. Inspect `source_import.modules` for the configuration and source details of each module. With `--mode verilog --source-aware --no-raise`, the report contains no generated files. To compile FIRRTL directly, use `--mode firrtl --no-raise`.

Read the report together with the process exit status. A translation failure can occur before a report exists. A later failure can leave generated files beside a report with `success: false`.

| Field | Diagnostic use |
| --- | --- |
| `success`, `strict`, `top` | Check the selected root and whether the import and raising passes succeeded under the intended policy. |
| `module_count`, `raised_files` | Compare the imported hierarchy with the files emitted by the generator. |
| `extern_modules`, `stub_modules` | Identify unresolved or substituted implementations. |
| `op_census` | Count operations by dialect and operation name. For the counter, look for register and multiplexer operations. |
| `modules` | Each record includes the name, line span, expected DSL features for behavior, sequential logic and memory, stub status, and per-module import diagnostics and counts. |
| `import_diagnostics`, `raise_diagnostics` | Separate ingestion errors from generator and formatter diagnostics. |
| `artifacts`, `mixed_import` | Locate the core MLIR and any additional artifacts. Mixed projects also record staged files, provenance and module origins where available. |

A successful report establishes translation status. See the [Ruby import API](./import.md) for programmatic checks. Apply known input vectors to the generated hardware. For a round trip, [compile the raised class afresh](../synthesis/legacy-ip-integration.md) to exercise the generated Ruby.

## Gate netlist export

`CIRCT::Synth::Lower.from_components(design, name: 'unit')` lowers a private working copy through CIRCT Synth. The resulting `CIRCT::Synth::IR` assigns dense one-bit net indices. Multi-bit ports map to arrays of net indices. Internal state outside the compiled hardware is unavailable. A writable memory can expand to state bits, address comparisons and selection logic. Estimate that cost before lowering a full RAM.

| Record | Fields and interpretation |
| --- | --- |
| `gates` | `type`, input net indices, one output and an optional constant value. Operations include `and`, `or`, `xor`, `not`, `mux`, `buf` and `const`. |
| `dffs` | D, Q, clock and optional enable, reset, initial value and additional write information. |
| `sr_latches` | Set, reset, enable and complementary outputs. |
| `schedule` | Indices into the combinational gate array in evaluation order. |
| `clock_inputs` | Input nets recognized as clocks. The lookup follows buffers and inversions back to input ports. |
| `inputs`, `outputs`, `net_count` | Port-to-net maps and the total number of net slots. |

To capture netlists during an existing Ruby run, set `RHDL_DUMP_NETLIST=1`. Each lowering writes `tmp/netlists/<name>.json` relative to the process working directory. Pass a distinct `name:` per design to prevent replacement. The default is `design`.

Use [the CLI gate batch](./cli.md#gate-batches) for catalog summaries and [the gate simulator](./gate-level.md) for interpreter, JIT and compiler backends. Native simulation packs independent vectors into groups of 64 lanes. The compiler can use wider SIMD on supported hosts. [The simulation guide](../simulation/gate-level-simulation.md) shows how to interpret a mask. Use [the gate diagram](./diagrams.md#ruby-graph-api) to follow a particular output back to its drivers.

The [exporter](https://github.com/circtio/circt-rb/blob/main/gems/circt-core/lib/rhdl/codegen.rb), [import task](https://github.com/circtio/circt-rb/blob/main/gems/circt-cli/lib/rhdl/cli/tasks/import_task.rb) and [netlist records](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/ir.rb) define these file contracts.
