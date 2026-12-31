---
title: "How a design is compiled"
tags:
  - architecture
  - compiler
  - ruby
---

`CIRCT.compile` turns a component into a **design**: a checked circuit with fixed widths, memory contents and pins. You can then simulate that design, draw it or export it as Verilog. Because all of these start from the same design, they always describe the same circuit.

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
  <figcaption>A design starts from one of the sources at the top. After it has been checked, you can use it for anything at the bottom. Select a block to read more about it.</figcaption>
</figure>

<a id="follow-a-design-through-the-compiler"></a>

## The steps of a compilation

| Step | What happens | If something looks wrong, check |
| --- | --- | --- |
| 1. Build the circuit (elaboration) | Ruby runs your class with its parameters and connects the components inside it | Port widths, instance names and parameter values |
| 2. Write FIRRTL | The Ruby frontend describes the circuit in [FIRRTL](../reference/glossary.md#firrtl), a hardware language used by compilers | Module names, source locations and memory contents |
| 3. Translate to hardware MLIR | LLVM CIRCT's `firtool` works out any missing widths and turns the circuit into basic hardware operations | Register resets |
| 4. Verify | The compiler checks that every operation is well formed and saves the result as bytecode | The compiler version, error messages and unknown operations |
| 5. Read the result | Ruby loads the checked modules so that you can inspect them | The top module's pins |
| 6. Prepare the output | The design becomes a simulation model, a netlist or Verilog | What the simulator supports, and your test vectors |

Not every design goes through all six. A tool that already produces [FIRRTL](../reference/compiler.md#compile-firrtl) starts at step 3, and imported Verilog or existing MLIR starts at step 4. The Ruby interpreter skips compilation altogether and runs your class directly.

<a id="specializing-an-interface-at-elaboration"></a>

## Compile one class at two widths

Parameters are fixed when the circuit is built. A width of 5 decides how many wires there are, while the number 5 on an input is only a value travelling along them. To change a width, you compile another design.

This program compiles the same inverter at two widths. After [setting up the compiler](../installation/dev-environment.md), save it as `interfaces.rb` at the workspace root and run `bundle exec ruby interfaces.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'

designs = [5, 8].map do |bits|
  d = CIRCT.compile(CIRCT::HDL::BitwiseNot, frontend: :ruby,
                    top: 'Invert', parameters: { width: bits })
  puts d.interface.map { |port| "#{port.name} is #{port.width} bits wide" }.join(', ')
  raise 'width mismatch' unless d.interface.all? { |pin| pin.width == bits }
  d
end
raise 'reused an incompatible design' if designs.map(&:fingerprint).uniq.size != 2
```

```text
a is 5 bits wide, y is 5 bits wide
a is 8 bits wide, y is 8 bits wide
```

Each design has a **fingerprint**, an identifier calculated from its contents. The program checks that the two are different, which is how the toolkit avoids using a model built for the wrong width.

<a id="capture-the-contents-of-a-rom"></a>

## Compile a ROM with its contents

Memory contents are part of the design as well. If you load a ROM and compile it, the design keeps the bytes that were in it at that moment, even if you change the Ruby object later. Save this as `capture.rb` and run `bundle exec ruby capture.rb`.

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
puts 'same pins, different designs'
```

```text
same pins, different designs
```

This example compiles an **object**, because the ROM had already been loaded. In most other cases, compile a **class** and pass `parameters:`. You can't pass parameters along with an object, because its parameters are already fixed.

<a id="compile-a-saved-unit"></a>

## Load a design you saved

You can save a design's bytecode and compile it again later without the original Ruby class. `frontend: :mlir` expects the contents and not a filename, so read a file with `File.binread` first. If the file contains several modules, name the one you want with `top:`. Save this as `reload.rb` and run `bundle exec ruby reload.rb`.

<!-- test:compiled -->
```ruby
require 'circt/core'
require 'circt/components'

original = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
loaded = CIRCT.compile(original.bytecode, frontend: :mlir, top: 'Add')
raise 'wrong top' unless loaded.top_name == 'Add'
raise 'changed interface' unless loaded.interface.map(&:to_h) == original.interface.map(&:to_h)
puts "loaded #{loaded.top_name} with #{loaded.interface.size} pins"
```

```text
loaded Add with 5 pins
```

The text and bytecode versions of a design can have different fingerprints even though they describe the same circuit. To find out whether two designs *behave* the same, run the same [test vectors](../tools/verification.md) on both. Use the fingerprint only to decide whether a saved model belongs to a design.

<a id="locate-a-failed-stage"></a><a id="choose-a-boundary-to-test"></a>

## If compilation fails

| What you see | What it means | What to do |
| --- | --- | --- |
| `CIRCT::FrontendError` | The input couldn't be read or translated | Check the frontend name, its options and the source |
| `CIRCT::InvalidModule` | The circuit was translated but isn't valid | Read the verifier's messages, which name the operation |
| The top module can't be chosen | There are several candidates, or the name doesn't match | Pass the exact name with `top:`, including upper and lower case |
| Compilation succeeds but the simulator refuses the design | It uses something this simulator doesn't support, or a module without source code | Read the [import report](../synthesis/legacy-ip-integration.md) and try another engine |
| Everything succeeds but the answers are wrong | The circuit is valid but doesn't do what you intended | [Test its behavior](../basics/testing-with-rspec.md) |

`CIRCT.compile` creates a new compiler for each call. Keep a `CIRCT::Compiler` object of your own only if you [add a frontend](./custom-frontends.md).

**Reference** · [Compiler API](../reference/compiler.md)
