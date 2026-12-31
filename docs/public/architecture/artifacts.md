---
title: "Compiled models and other build files"
tags:
  - architecture
  - compiler
  - artifacts
---

Compiling a design can produce several kinds of file. This page explains which one to keep, how to run a saved model on another computer, and how the cache works.

| File or value | Keep it to |
| --- | --- |
| `CIRCT::Codegen.verilog(design)` | Use the design in other hardware tools |
| Model directory | Run a simulation again without compiling |
| `design.bytecode` | Continue compiling later with the same compiler version |
| `design.mlir` | Read or review the compiled circuit |
| `design.firrtl` | Repeat the compilation from its [FIRRTL input](../reference/compiler.md#compile-firrtl) |
| `design.debug_map.to_h` | Connect signals to the source code that drives them |
| VCD recording | Review what happened in one simulation |

<a id="build-and-cache-a-simulation-model"></a>

## Build and save a model

This program builds a model of a five-bit inverter in `build/models` and writes its location to `invert.path`. [Build the native interpreter](../installation/dev-environment.md#build-the-native-simulation-engines) first, then save it as `build_model.rb` and run `bundle exec ruby build_model.rb`.

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/sim/rust'

design = CIRCT.compile(CIRCT::HDL::BitwiseNot, frontend: :ruby,
                       top: 'Invert5', parameters: { width: 5 })
model = CIRCT::Backends.default.build(design, backend: :interpreter,
                                      cache: 'build/models', debug: true)
File.write('invert.path', File.dirname(model.path))
puts "built model #{model.model_id[0, 8]}"
```

A model is a **directory**. Its manifest records the design, engine, platform, tool versions and options, along with a checksum for each file. With `debug: true`, it also contains `sources.json`, which connects signals to source code.

The Rust interpreter, JIT and compiler backends use a binary execution plan called RHDP. Arcilator and Verilator build native libraries from private copies of the design. Each backend prepares its own model from the same verified hardware.

<a id="load-the-cached-model-in-a-separate-process"></a>

## Run the saved model

This second program opens the model without compiling anything. Save it as `replay.rb` in the same directory and run `bundle exec ruby replay.rb`.

<!-- test:native -->
```ruby
require 'circt/sim/rust'

model = CIRCT::Model.load(File.read('invert.path'), backend: :interpreter)
CIRCT::Session.open(model) do |sim|
  sim.poke(:a, 2).evaluate.expect(:y, 29)
  sim.poke(:a, 31).evaluate.expect(:y, 0)
end
puts 'replay passed'
```

```text
replay passed
```

To use a model on another computer, copy the whole directory. The other computer needs the same platform and a matching version of the engine. A saved interpreter model or standalone RTL model can run without the CIRCT toolchain. JIT and compiler backends may need additional code generation tools.

> [!WARNING]
> Open only models you trust, because they can contain native code. The loader's checks find damaged or outdated files, but they can't tell you who made them.

If the loader reports a mismatch, build the model again in an empty cache directory.

<a id="resolve-a-signal-to-its-ruby-source"></a>

## Find the source of a signal

`design.debug_map.resolve('y')` returns the places in your Ruby code that drive the signal `y`. There can be more than one, because the compiler sometimes joins several operations together. Use the signal's full name, as shown in the schematic or in a recording. [Debug a circuit](../tools/debugging.md) shows how to get from a wrong value to the code behind it.

If you compile saved MLIR and pass `hints:`, include the original source files as well. Hints are ignored for any file that has changed. You may also see `design.source_map`, which is an older version of this feature that describes whole modules.

<a id="cache-behavior"></a>

## How the cache works

Models are cached in `$XDG_CACHE_HOME/rhdl/models`, or in `~/.cache/rhdl/models` if that variable isn't set. The cache notices when you change the top module, parameters, memory contents, engine options or tools, and builds a new model. Sessions never share register or memory values, even when they use the same model.

The larger example boards keep an extra [build record](https://github.com/circtio/circt-rb/blob/main/gems/circt-core/lib/rhdl/codegen/build_manifest.rb) of their Verilog, headers, tools and options. If you save the state of a board, keep it together with the model it came from, because it won't load into a different one. Browser snapshots use another format and can't be opened as models.

**Reference** · [Compiler API](../reference/compiler.md)
