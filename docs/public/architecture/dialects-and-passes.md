---
title: "Dialects and passes"
tags:
  - architecture
  - compiler
  - mlir
---

Two compiler terms are worth knowing if you read error messages or import reports. A **dialect** is a group of related operations, such as the ones for registers. A **pass** is one step that changes or checks a design, such as removing a calculation whose answer is already known.

<a id="hardware-dialects-and-execution-profiles"></a>

## Dialects used in this toolkit

The first part of an operation's name is its dialect, so `comb.xor` belongs to `comb`.

| Dialect | What it describes |
| --- | --- |
| `firrtl` | Circuits as they arrive from Ruby or Chisel, before [translation](../reference/compiler.md#compile-firrtl) |
| `hw` | Modules, instances, constants and outputs |
| `comb` | Logic without memory, such as arithmetic, comparisons and selection |
| `seq` | Clocks, registers and memories |
| `moore`, `llhd` | Imported Verilog that hasn't been simplified yet |
| `arith`, `scf` and control flow | Calculations and processes that need more translation |
| `sv` | SystemVerilog, just before export |
| `arc` | Designs being prepared for the Arcilator simulator |

A finished design uses mostly `hw`, `comb` and `seq`. Simulators declare what they accept as a **profile**, and the one in general use is `hw-comb-seq-1`, named after those three. A simulator can still have its own limits on memories, widths or clocks.

[Imported Verilog](../synthesis/legacy-ip-integration.md) usually needs the most work, because it can contain processes, delays and wires with several drivers. The compiler rewrites these as simple logic and registers wherever it safely can. To see which passes were used, inspect `design.provenance`.

<a id="count-operations-per-module"></a>

## Count the operations in a design

This program lists the operations in the library register. After [setting up the compiler](../installation/dev-environment.md), save it as `count_ops.rb` in an empty directory and run `bundle exec ruby count_ops.rb`. It also writes `store.mlir` for the next section.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'

design = CIRCT.compile(CIRCT::HDL::Register, frontend: :ruby, top: 'StoreByte')
design.hierarchy.each do |name, mod|
  puts name
  mod.operations.map(&:name).tally.each { |op, count| puts "  #{op} x#{count}" }
end
verified = CIRCT::Verifier.compile(design.mlir)
raise 'no bytecode' if verified.bytecode.empty?
File.write('store.mlir', design.mlir)
```

```text
StoreByte
  hw.constant x1
  seq.to_clock x1
  seq.firreg x1
  comb.mux x1
  hw.output x1
```

The register itself is `seq.firreg`, and `comb.mux` is its enable: it chooses between the new and the old value.

`CIRCT::Verifier` checks a design on its own. If that is all your program needs, load `circt/verifier` instead of the whole core. `CIRCT::Verifier.verify!` returns a fingerprint, and `compile` also returns the bytecode.

<a id="inspect-a-pass-in-isolation"></a>

## Run a single pass

The `circt-opt` program runs passes directly. In the directory with `store.mlir`, this prints a simplified version and leaves the file unchanged.

```sh
circt-opt --version
circt-opt --canonicalize --cse store.mlir
```

`--canonicalize` simplifies operations, and `--cse` (common subexpression elimination) calculates repeated expressions only once. Afterwards, check that the pins are the same and that each register still has the same clock and reset. A different number of operations is normal and doesn't tell you whether the circuit is still correct. To find that out, run its [tests](../simulation/rtl-simulation.md).

For everyday use, stay with [`CIRCT.compile`](./compilation-pipeline.md), which runs the right passes and always verifies the result. `CIRCT::Tooling` and `CIRCT::Host` contain the lower-level parts it is made from.

**Reference** · [Compiler API](../reference/compiler.md) · [Gate netlists and simulation](../reference/gate-level.md)
