---
title: "Importing HDL as Ruby"
tags:
  - reference
  - compiler
  - import
  - ruby
---

This page describes how to read existing Verilog, VHDL, FIRRTL or MLIR and turn it into Ruby classes. It lists which language features are supported and how to deal with the ones that aren't. For a first example, see [Import Verilog and VHDL](../synthesis/legacy-ip-integration.md). For the command line, see [Import from the command line](./export.md#import-from-the-command-line).

## Choose a method

You don't always need Ruby code. If you only want to simulate or convert existing hardware, compiling it is enough, and works for more designs.

| You want to | Use | Result |
| --- | --- | --- |
| Run or convert existing hardware | `CIRCT.compile(path, frontend: :verilog, top: name)` | A design |
| Load saved MLIR | `CIRCT::Design.from_mlir(bytes, top: name)` | A design |
| Look inside an MLIR file | `CIRCT::Import.from_mlir(bytes)` | A report |
| Get Ruby with adjustable parameters from Verilog | `CIRCT::Import.from_source(path, frontend: :verilog, top: name)` | A report with Ruby code |
| Get Ruby from FIRRTL | `CIRCT::Import.from_firrtl(text)`, or `from_source` with `frontend: :firrtl` | A report with Ruby code |
| Turn a design into Ruby files | `CIRCT::Raise.to_dsl(design, out_dir: dir, strict: true)` | A list of files |
| Turn a design into Ruby text | `CIRCT::Raise.to_sources(design, strict: true)` | The text of each class |
| Turn a design into classes you can use now | `CIRCT::Raise.to_components(design, strict: true)` | The classes, by name |

Load `circt/import` for import reports and `circt/raise` for the methods of `CIRCT::Raise`. The [Rust importer](https://github.com/circtio/circt-host/blob/main/crates/circt-import/README.md) reads typed declarations and operations. *Raising* recovers the structure of the hardware from them. Ruby prints that structure as editable classes.

Check `success?` on import and raising reports. If it's false, `diagnostics` says why. Direct compilation returns a design or raises an exception.

<a id="generate-ruby-from-source"></a>

## Create Ruby from source code

These methods read the source before it's simplified, so the Ruby code stays close to the original. They need the [workspace and compiler](../installation/dev-environment.md).

### Verilog and SystemVerilog

Only source-aware Verilog and SystemVerilog import needs the Python package `pyslang`. Python extracts facts from Slang. Rust checks the interfaces, instances and event controls against CIRCT's Moore reader with the same defines, includes and parameters. A disagreement stops the import.

```sh
python3 -m venv .venv-circt
.venv-circt/bin/python -m pip install pyslang==10.0.0
export CIRCT_SLANG_PYTHON="$PWD/.venv-circt/bin/python"
```

Set `CIRCT_SLANG_PYTHON` again in every new terminal to use the virtual environment. Otherwise the importer uses `python3` on PATH.

The following program writes a small SystemVerilog module and converts it. Save it as `echo.rb` and run `bundle exec ruby echo.rb`. It also creates `Echo.sv` and a `build` folder next to your program.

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
puts report.metadata.dig('modules', 'Echo', 'configuration')
files = CIRCT::Raise.to_dsl(report, out_dir: 'build/echo', strict: true)
abort files.diagnostics.map(&:message).join("\n") unless files.success?
puts files.files_written
```

```text
reusable
build/echo/echo.rb
```

If your source uses include files or macros, pass `include_dirs: ['rtl/include']` and `defines: { 'USE_FIFO' => '1' }`.

### FIRRTL and CHIRRTL

For Chisel output, the importer parses FIRRTL, lowers CHIRRTL and infers widths and resets. Rust reads the resulting typed circuit before it becomes hardware MLIR, preserving bundles, vectors and conditional connections. This path works without Python. The generator has already chosen the parameters, so it produces a fixed configuration. To change a parameter, run the Chisel generator again and import the new file.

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

The circuit's own name is used as `top:` unless you choose another module.

<a id="reusable-widths-and-signedness"></a>

## Which parameters stay adjustable

After a Verilog import, some Ruby classes can be resized and some can't. The report says which, under `configuration`.

| `configuration` | Meaning |
| --- | --- |
| `reusable` | You can choose other values when you create the component, for example `SimpleMult.new('product', widtha: 3, widthb: 5, widthp: 8)`. The defaults are the values from the import. The original defaults are in `declared_defaults`. |
| `fixed` | The class works only for the values used in the import. To change them, import the source again. |

If a class with parameters is `fixed`, `fixed_reason` gives the first reason found, with the file, line and column. These are the common ones.

| `code` | Why the class is fixed |
| --- | --- |
| `bit_select` | It uses a fixed bit such as `data[7]`, which might not exist at another width |
| `child_instance` | It contains another module that can't be resized in the same way |
| `case_width` | A `case` compares a value whose width would change |
| `derived_dimension` | A local signal has a calculated width such as `[WIDTH:0]` |
| `named_type` | A `typedef` or `type(…)` hides how the width changes |
| `typed_parameter` | The parameter has a type of its own, which could cut off a new value |

Some things to remember:

- **Set the width in Ruby, before compiling.** Exported FIRRTL, MLIR or Verilog has only one size. Changing the parameter in the exported file doesn't resize anything.
- **Test every width you use** against the original source.
- **Give parameters an explicit type.** A Verilog parameter without one takes the type of the value you pass, and that can change the result of arithmetic. The importer fixes the class, or reports an error, when this matters.

<a id="passing-a-width-to-a-child"></a>

### Modules inside other modules

A module that only passes its width on, as in `Leaf #(.N(WIDTH)) u(.d(x), .q(y));`, can stay adjustable. In Ruby this becomes `instance :u, Leaf, N: :WIDTH`, and changing `WIDTH` resizes both.

This works if both modules have one parameter without a type, the inner module is itself reusable and the connections are whole signals. An expression such as `WIDTH + 1`, or connecting only part of a signal, makes the outer class fixed.

<a id="how-much-of-a-design-stays-parameterized"></a>

### How much of a real project stays adjustable?

These are the results for the larger examples in the workspace. Each number except the last counts Ruby classes. One Verilog module can produce several, one for each size.

| Project | Adjustable | Fixed, with parameters | No parameters | Total | Verilog modules with an adjustable class |
| --- | ---: | ---: | ---: | ---: | ---: |
| [ao486](../showcase/ao486.md) | 1 | 8 | 45 | 54 | 1 of 4 |
| [SPARC64 S1](../showcase/sparc64.md) | 264 | 12 | 214 | 490 | 17 of 26 |
| [SPARC64 W1](../showcase/sparc64.md) | 264 | 14 | 215 | 493 | 17 of 28 |
| [OpenSPARC T1](../showcase/open-sparc-t1.md) | 474 | 83 | 812 | 1,369 | 26 of 86 |

W1 includes everything in S1. All the classes contain ordinary Ruby code that you can edit, whether their size is adjustable or not.

In OpenSPARC T1, 68 of the 83 fixed classes are fixed because of a module inside them. To see the numbers and reasons for a project, run this in the workspace. It needs only Ruby. Add `ao486`, `s1_top`, `W1` or `OpenSPARCT1` to show just one.

```sh
ruby --disable-gems packages/circt-workspace/verify_imports.rb --report
```

To list the reason for each class, read the report directly:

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

To check that the generated files are still up to date, run `bundle exec ruby packages/circt-workspace/verify_imports.rb`. This imports everything again and needs the original source code and import tools.

Two examples aren't in the table. [riscv-mini](../showcase/riscv-mini.md) comes from Chisel, and the [Game Boy](./game-boy.md) import mixes Verilog with VHDL, so all of their classes are fixed.

## Supported SystemVerilog

If the importer meets something it can't convert correctly, it stops with an error and a source location. It never guesses. This section lists what to expect and what to change.

### Widths and signs

Verilog's rules for mixing signed and unsigned values are kept exactly. They can be surprising, so here is an example.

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

With `a = 4'hf`, `u = 1` and a `WIDTH` of 9:

| Output | Result | Why |
| --- | --- | --- |
| `copied` | `9'h1ff` | `a` is signed, so −1 is extended with ones |
| `mixed` | `9'h1f1` | `u` is unsigned, which makes the whole sum unsigned. `a` is extended with zeros before it's inverted. |

A cast such as `$signed(u + u)` doesn't change the width. With a four-bit `u = 7`, it calculates `4'he` first, and extends that afterwards.

The [width tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/source_verilog_spec.rb) compare many such expressions with the original Verilog.

<a id="packed-selections"></a>

### Arrays of bits

You can select elements of a packed array. For `input [3:0][7:0] lanes` with the value `32'h12345678`:

| Expression | Result |
| --- | --- |
| `lanes[1]` | `8'h56` |
| `lanes[2 -: 2]` | `16'h3456`, which is two elements |
| `lanes[1]`, if the range were `[0:3]` | `8'h34`, because the elements are numbered from the other end |

The index can be a signal. If you write to an element chosen by a signal, do it inside an `always` block. `assign y[idx] = word;` isn't supported. A constant index outside the range is an error.

<a id="two-state-limits"></a>

### Unknown and disconnected values

The simulators know only 0 and 1, so logic that depends on X or Z is rejected. For example, `1'bx === 1'bx` in a condition is an error. Code that is never used is skipped.

A `?` in a `casez` or `casex` pattern is allowed, and means that the bit doesn't matter. An X in a `casez` pattern isn't.

Inspect `startup_unknown` for uninitialized state. When you compare with the original, reset the circuit or fill the pipeline before checking affected outputs. Before that, the original can show X where the import shows 0. An unconnected input needs an explicit integer binding keyed by `Module.port`.

<a id="clock-phases-and-memories"></a>

### Always blocks and memories

| In your source | What happens | What to do |
| --- | --- | --- |
| `always_comb` or `always @*` | Supported | |
| `always @(clk) q = d;` | Rejected, because not every signal it reads is listed | List every signal, or use `always_comb` |
| `always_latch` | Supported. The report lists the signal under `level_sensitive` and `startup_unknown`. | Test it first while the latch is open, then while it's closed |
| A latch written only in part, or with a starting value | Rejected | Write the whole signal, and remove the starting value |
| `always_comb` that doesn't give a value in every case | Rejected | Add the missing assignment |
| A variable with a starting value inside a repeating block | Rejected, because Verilog sets it only once | Move it out of the block, or make it `automatic` |
| Blocking writes to a memory | Supported. A later read in the same block sees the new value, and the last write wins. | |
| Nonblocking writes to a memory | Supported. They take effect at the clock edge. | |

<a id="inspect-a-translation-unit"></a>

## Look inside a file

`CIRCT::Import.from_mlir` verifies MLIR assembly or bytecode before exposing its modules. This example asks for a top module that's absent from a valid library. The report still lists the module that's present.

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

```text
Top module 'Missing' not found in CIRCT package
```

Use `top:` to select one root from a library. For omitted implementations, include `hw.module.extern` declarations with their complete signatures. The report lists them in `external_modules`. Supply their implementations before running the design.

An `import.verify` diagnostic means verification failed. The report has no partial modules, even with the default `strict: false`. Correct the MLIR before importing again.

<a id="source-preparation"></a>

## How the source is prepared

Direct Verilog and mixed-language compilation works without Python. It goes through hardware MLIR, where the generator parameters and original control flow may already be gone. To preserve those details, [start with the source](#generate-ruby-from-source).

1. `circt-verilog` reads Verilog. For a [mixed project](../synthesis/legacy-ip-integration.md#import-vhdl-or-mixed-projects), GHDL first converts the VHDL to Verilog.
2. The importer finds the registers, together with their resets and starting values.
3. The native importer unrolls supported loops, converts branches to multiplexers and resolves zero-delay signal updates.
4. CIRCT verifies the hardware. The simulated design and the Ruby raising tools both read operations from that verified hardware.

Source locations refer to your files where possible. For VHDL, a location that starts with `generated_vhdl/` is in the converted file, because GHDL gave no original position.

> [!WARNING]
> The pinned Moore reader can drop an initializer on an output declaration such as `output reg q = 1'b1`. Direct compilation reports this when the variable points to the declaration in the main source file. Macros, includes and remapped locations can hide it. Use `initial q = 1'b1` for direct compilation or use `from_source` and `CIRCT::Raise.to_components` to preserve the initializer. Check the first cycle in the generated design.

<a id="process-normalization"></a>

### What can go wrong

| Problem | What to do |
| --- | --- |
| Delays such as `#10` | Remove them. The importer handles only logic and clock edges. |
| An event it doesn't recognize | Rewrite the block as an ordinary clocked or combinational one |
| A loop whose length isn't known | Give it a fixed number of rounds |
| Two sources driving one signal | Decide which one should win, and write that as logic |

> [!WARNING]
> `wired_or: ['module.bus']` allows several drivers on one bus, by combining them with OR. Use it only if every inactive driver outputs zero, as in the sprite circuit of the [Game Boy](./game-boy.md). Otherwise the result is wrong, without an error.

<a id="reset-and-storage-semantics"></a>

## Resets and memories

When you look at the generated code or the MLIR, these rules explain what you see.

| In the MLIR | How it behaves |
| --- | --- |
| `seq.compreg` | Its reset waits for the clock |
| `seq.firreg` | Its reset can be either kind. An asynchronous reset needs a constant value. |
| Reading an array with a signal as the index | An index beyond the end gives zero |
| `seq.firmem` with an immediate read | Outputs zero while reading is off. After a write, it shows the new value. |
| `seq.firmem` with a clocked read | Keeps its value while reading is off. A read during a write to the same address gives the old value. |
| `seq.firmem` with writes | Only whole words. Writing part of a word, longer delays and reading the new value during a write are errors in a strict import. |

If your memory has to write part of a word, the [AO486 memory models](https://github.com/circtio/circt-workspace/tree/main/examples/common/memories) show one way to do it.

In the Ruby DSL, a reset is asynchronous unless you write `reset_kind: :sync`. If a source gives a register both a reset and a starting value under a condition, they have to agree, or the import fails.

<a id="regenerate-ruby"></a>

## Create Ruby from a design

Use the methods of `CIRCT::Raise` for this. If any class can't be created with `strict: true`, `success?` is false, and the class is left out.

A `raise.name` error means that two names became the same in Ruby, such as `way.0` and `way_0`. Rename one of them in the source, or use the compiled design without converting it.

<a id="round-trip-a-counter"></a>

### Example: convert a counter to Verilog and back

This program exports the library's counter as Verilog, imports it and creates a Ruby class. It then runs the original and the new class with the same inputs.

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

This only checks the reset and counting upwards. For a real design, also test loading, wrapping around, the enable and a reset between two clock edges, and run the same vectors on a [compiled session](./simulation.md#session-methods).

### Compile generated classes

Compiling a generated class elaborates its Ruby declarations into a typed circuit. This works without the original HDL checkout. `fresh: true` bypasses the compiled design cache, which is useful when checking the complete round trip.

Check `design.source_map` for `:generated` on modules compiled from Ruby. Imported definitions in a linked design have the value `:source`. Compare behavior against the original hardware with the same input vectors.

<a id="wrapping-and-source-reuse"></a>

## Put an imported module inside another

Load the hardware, then call `design.wrap` with a Ruby component. Each entry in `bindings:` maps an instance name in the wrapper to a module symbol from the imported design. The native linker checks the ports and retains the imported implementation.

<!-- test:compiled -->
```ruby
require 'circt/core'
require 'circt/dsl'

imported = CIRCT::Design.from_mlir(<<~MLIR, top: 'Invert')
  hw.module @Invert(in %a: i8, out y: i8) {
    %ones = hw.constant 255 : i8
    %value = comb.xor %a, %ones : i8
    hw.output %value : i8
  }
MLIR

class InverterPorts < CIRCT::Component
  external 'Invert'
  input :a, width: 8
  output :y, width: 8
end

class Board < CIRCT::Component
  input :data, width: 8
  output :result, width: 8
  instance :logic, InverterPorts
  port :data => [:logic, :a]
  port [:logic, :y] => :result
end

board = imported.wrap(Board, top_name: 'Board', bindings: { logic: 'Invert' })
raise 'wrong binding' unless board.top_instances == { 'logic' => 'Invert' }
raise 'lost source' unless board.source_map == { 'Board' => :generated, 'Invert' => :source }
```

The wrapper must instantiate the selected top. Bind every direct child explicitly, even when its name matches an imported module. You can add logic in the wrapper itself. Bindings accept integer and clock ports. Flatten aggregate ports before linking.

The project's own tests cover the [import methods](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/api_spec.rb), [creating Ruby](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/raise_spec.rb) and [adjustable modules](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/codegen/circt/source_wrapper_spec.rb).
