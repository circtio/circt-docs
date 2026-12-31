---
title: "Read a compiled design"
tags:
  - architecture
  - compiler
  - mlir
---

After compilation, your circuit is stored as MLIR. [MLIR](https://mlir.llvm.org/) is a general format for compilers, and [LLVM CIRCT](https://circt.llvm.org/) adds a vocabulary for hardware to it. You can print it as text, which is useful when you want to know exactly what the compiler made from your Ruby code.

<a id="inspect-a-verified-design"></a>

## Print the compiled circuit

This program compiles a five-bit inverter and prints it. After [installing the compiler](../installation/dev-environment.md), save it as `inspect_design.rb` and run `bundle exec ruby inspect_design.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/core'

design = CIRCT.compile(CIRCT::HDL::BitwiseNot, frontend: :ruby,
                       top: 'Invert5', parameters: { width: 5 })

puts design.mlir
raise 'wrong pins' unless design.interface.map(&:width) == [5, 5]
raise 'missing inverter' unless design.operations.any? { |op| op.name == 'comb.xor' }
```

The first part of the output looks like this. The parts beginning with `loc` point back to the source code and are left out here.

```text
module {
  hw.module @Invert5<width: i3 = -3>(in %a : i5, out y : i5) {
    %c-1_i5 = hw.constant -1 : i5
    %0 = comb.xor bin %a, %c-1_i5 : i5
    hw.output %0 : i5
  }
}
```

The type `i5` means five bits. The compiler has expressed "invert" as an XOR with −1, because −1 in five bits is `11111`, and XOR with 1 flips a bit.

| Operation | What it does |
| --- | --- |
| `hw.module` | Starts a module and lists its pins |
| `hw.constant` | Creates a fixed value, here five ones |
| `comb.xor` | Combines that constant with `a` |
| `hw.output` | Connects the result to the output pin |

Names that start with `%` are values. To find out where a value comes from, look for the line that defines it. The lines aren't steps in time: they all describe hardware that works at once.

To see the step before this one, `puts design.firrtl` prints the [FIRRTL](../reference/glossary.md#firrtl) the native builder produced from the Ruby component.

<a id="design-inspection-api"></a>

## Inspect a design from Ruby

| Method | Use it to |
| --- | --- |
| `top_name` and `interface` | Get the top module's name and its pins |
| `top` and `modules` | Look at the top module, or at every module |
| `hierarchy` and `operations` | List the operations inside the selected circuit |
| `flat` | See the whole circuit with its instances joined together, and find the final name of a signal |
| `firrtl` | Read the [input given to firtool](../reference/compiler.md#compile-firrtl) |
| `mlir` and `bytecode` | Print the design, or save it in binary form |
| `debug_map.resolve('y')` | Find the Ruby code that drives a signal |

A signal inside a component gets a longer name that includes the component's instance name. Look up the exact name in the [schematic](../tools/diagrams.md) or in a recorded waveform. Don't write tests that depend on names the compiler made up, because those can change.

> [!NOTE]
> When a design passes verification, it means that the circuit is well formed. It can still compute the wrong answer, so [test its behavior](../basics/testing-with-rspec.md) before you export it.

**Reference** · [Compiler API](../reference/compiler.md)
