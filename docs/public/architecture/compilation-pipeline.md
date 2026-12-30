---
title: "Compilation pipeline"
tags:
  - architecture
  - compiler
  - ruby
---

Compile after selecting the parameters, memory contents and top module. Keep the returned `CIRCT::Design` and pass it to each consumer. This makes the compiler input reproducible even if a testbench later changes the Ruby object.

<figure class="circuit-figure">
  <div class="drawing">
    <div class="bank">
      <a class="node" href="../reference/compiler.md#compile-firrtl"><span>Ruby or FIRRTL</span><small>Lower with firtool</small></a>
      <a class="node" href="../synthesis/legacy-ip-integration.md"><span>HDL</span><small>Import sources</small></a>
      <a class="node" href="./circt-ir-overview.md"><span>MLIR</span><small>Read text or bytes</small></a>
    </div>
    <svg class="wires" viewBox="0 0 600 36" preserveAspectRatio="none" aria-hidden="true">
      <path d="M100 0V10Q100 16 106 16H494Q500 16 500 10V0M300 0V36M294 29L300 36L306 29"/>
      <circle cx="300" cy="16" r="3.5"/>
    </svg>
    <a class="node core" href="./artifacts.md"><strong>CIRCT::Design</strong><small>Selected top and verified bytecode</small></a>
    <svg class="wires" viewBox="0 0 600 36" preserveAspectRatio="none" aria-hidden="true">
      <path d="M300 0V36M100 36V22Q100 16 106 16H494Q500 16 500 22V36M94 29L100 36L106 29M294 29L300 36L306 29M494 29L500 36L506 29"/>
      <circle cx="300" cy="16" r="3.5"/>
    </svg>
    <div class="bank">
      <a class="node" href="../simulation/rtl-simulation.md"><span>Session</span><small>Build and execute</small></a>
      <a class="node" href="../synthesis/verilog-export.md"><span>Verilog</span><small>Export the hierarchy</small></a>
      <a class="node" href="../synthesis/gate-synthesis.md"><span>Netlist</span><small>Lower to gates</small></a>
    </div>
  </div>
  <figcaption>Choose one source at the top. Once verified, the same design can feed all three consumers. Follow any block to inspect its interface.</figcaption>
</figure>

## Follow a design through the compiler

| Stage | Input → result | Check at this boundary |
| --- | --- | --- |
| Elaboration | Ruby class and parameters → component hierarchy | Port widths, instance names, parameter values |
| Ruby emission | Hierarchy → FIRRTL circuit | Specialized modules, source locations and memory images |
| FIRRTL lowering | Circuit → HW, Comb and Seq MLIR | Width inference, register resets and SDK annotations |
| Verification | Hardware MLIR → verified bytecode | Compiler release, diagnostics, unknown operations |
| Projection | Verified unit → typed module views | Top interface and source locations |
| Target preparation | Design → netlist, HDL or backend model | Target capabilities and test vectors |

A tool that produces [FIRRTL](../reference/compiler.md#compile-firrtl) can start at the lowering stage. Existing hardware MLIR and normalized HDL imports join at verification. Every compiled backend receives a verified design. The reference interpreter executes Ruby directly.

`CIRCT.compile` creates a compiler for a single call. Keep a `CIRCT::Compiler` object when you need [local registered frontends](./custom-frontends.md).

## Capture the contents of a ROM

Run this with `bundle exec ruby capture.rb` after [compiler setup](../installation/dev-environment.md). Each compile captures the current image in an initialized ROM. The first design retains its own identity when the Ruby testbench replaces a byte.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'

rom = CIRCT::HDL::ROM.new('boot')
rom.load_contents([0x10, 0x20])
first = CIRCT.compile(rom, frontend: :ruby, top: 'Boot')

rom.load_contents([0x11, 0x20])
second = CIRCT.compile(rom, frontend: :ruby, top: 'Boot')
raise 'image change missing' if first.fingerprint == second.fingerprint
raise 'interface changed' unless first.interface.map(&:to_h) == second.interface.map(&:to_h)
puts first.fingerprint, second.fingerprint
```

Use a **class** with `parameters:` to specialize the hardware. Use an **instance** when a loader has already initialized memory or chosen parameter values. An instance has fixed parameters and cannot accept a second set at compile time. Distinct child images can require distinct definitions even if both children share a Ruby class.

## Compile a saved unit

This independent example reloads bytes directly. `frontend: :mlir` takes the contents, so use `File.binread` for a file. Supply the top explicitly when a library contains more than one possible root.

<!-- test:compiled -->
```ruby
require 'circt/core'
require 'circt/components'

original = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
loaded = CIRCT.compile(original.bytecode, frontend: :mlir, top: 'Add')
raise 'wrong top' unless loaded.top_name == 'Add'
raise 'changed interface' unless loaded.interface.map(&:to_h) == original.interface.map(&:to_h)
puts CIRCT::Codegen.verilog(loaded)
```

Text and bytecode can describe the same hardware while carrying different build fingerprints. Use a shared [test vector suite](../tools/verification.md) to check behavior. Use the [artifact identity](./artifacts.md) to decide whether a stored model matches a build.

## Locate a failed stage

A `CIRCT::FrontendError` points to input dispatch, frontend options or a source translator. A `CIRCT::InvalidModule` reports verifier diagnostics. If top selection fails, inspect the module names and pass the exact symbol, including case. A successful import can still contain an external declaration or operation an engine cannot execute. Check the [import report](../synthesis/legacy-ip-integration.md) and the engine's supported profile before building a model.

## Specializing an interface at elaboration

One component can supply a testbench, a schematic and an HDL export. The verified design keeps the top module and its pin types consistent across those consumers.

A software build can specialize an implementation before runtime. The hardware equivalent is elaboration. A width of five determines how many bits a circuit contains. A value of five is one possible input to that circuit.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Source</span><small>Ruby class, loaded instance or HDL</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Verified design</span><small>Typed ports, modules and wiring</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Consumer</span><small>Session, schematic, netlist or Verilog</small></div>
  </div>
</figure>

The runtime acts on a particular design. Changing a ROM image or a width means compiling another design. Changing the input bits takes a simulation step or evaluation.

The two generated inverters use the same Ruby definition. Their port widths and design fingerprints differ. Both expose the same pair of signal names.

Set up the [compiler environment](../installation/dev-environment.md). Save `interfaces.rb` at the workspace root and run `bundle exec ruby interfaces.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'

designs = [5, 8].map do |bits|
  d = CIRCT.compile(CIRCT::HDL::BitwiseNot, frontend: :ruby,
                    top: 'Invert', parameters: { width: bits })
  p d.interface.map { |port| [port.name, port.width] }
  raise 'width mismatch' unless d.interface.all? { |pin| pin.width == bits }
  d
end
raise 'reused an incompatible design' if designs.map(&:fingerprint).uniq.size != 2
```

Inspect `designs.first.mlir` to see the five-bit constant and XOR. `designs.first.bytecode` contains the verified binary representation. The compiler can read either form.

### Choose a boundary to test

| Boundary | What to verify | Guide |
| --- | --- | --- |
| Elaboration | Expected port names, parameters and memory contents | [Compilation stages](#follow-a-design-through-the-compiler) |
| Verification | Valid operations and a unique top | [Dialects](dialects-and-passes.md) |
| Model build | Backend, target and artifact identity | [Artifacts](artifacts.md) |
| Execution | A known output after each input transition | [Session tests](../tools/verification.md) |

Bring in a [custom frontend](custom-frontends.md) to change which source objects are accepted. Register a [backend plugin](backend-plugins.md) to change how a verified design runs.

**Reference** · [Compiler API](../reference/compiler.md)
