---
title: "What is CIRCT?"
tags:
  - introduction
  - circt
---

This toolkit lets you describe a digital circuit in Ruby, test it, simulate it and export it as Verilog. It combines a Ruby hardware language, a test API, a compiler and several simulation engines.

> [!NOTE]
> The name CIRCT refers to two things. **LLVM CIRCT** is an [open-source compiler project](https://circt.llvm.org/) for hardware designs. **This toolkit** ([circtio](https://github.com/circtio/circt-workspace)) uses that compiler and adds Ruby, simulation and debugging tools around it. In these docs, "CIRCT" on its own means the toolkit, and the upstream project is always called LLVM CIRCT.

<a id="a-combinational-testbench"></a>

## Test your first gate

Set A and B to 1 in the simulator below and compare XOR with OR. XOR outputs 0 because the inputs agree. OR outputs 1 because at least one input is high. The circuit computes every gate at once, so selecting a gate only changes which output you are looking at.

<div data-lab="gates"><a hidden href="https://circt.io/embed/v1/index.html?demo=gates&view=inspect">Open this circuit on circt.io</a></div>

The next program runs the XOR part of that experiment on your own machine. Save it as `xor.rb`, then [run it](../installation/getting-started.md#run-the-examples) with `ruby xor.rb`.

```ruby
require 'circt/dsl'

class Different < CIRCT::Component
  input :a
  input :b
  output :y
  behavior { y <= a ^ b }
end

gate = Different.new('compare')
gate.set_input(:a, 1)
gate.set_input(:b, 1)
gate.propagate
raise 'expected 0' unless gate.get_output(:y) == 0
puts "1 XOR 1 = #{gate.get_output(:y)}"
```

```text
1 XOR 1 = 0
```

The class describes the hardware, and `behavior` says how the output depends on the inputs. The lines after the class are the testbench. They create the circuit, set its pins, let the logic settle with `propagate` and check the answer. If you change `^` to `|`, the check fails for the same two inputs.

<a id="components-testbenches-and-compiler-inputs"></a>

## Building a circuit and running it

There are two separate steps to keep in mind. First, Ruby runs your class to build the circuit, which is called **elaboration**. Parameters such as the number of bits in a register are fixed at this point. Then the circuit runs, and changing a pin changes the values flowing through it without changing the circuit itself.

If you come from software, these comparisons may help.

| In software you | In hardware you |
| --- | --- |
| Configure a dependency | Create a component with fixed parameters and connect its ports |
| Run a unit test | Drive input values, let the circuit settle and check the outputs |
| Advance an event loop | Apply a clock edge, so all registers sample their inputs together |
| Inspect a failing run | Trace signals over time, find the first wrong value and follow it to its source |
| Produce a build artifact | Compile a design to a simulation model or export Verilog |

You don't have to start from Ruby. The compiler also accepts existing Verilog, SystemVerilog and VHDL, as described in [Import Verilog and VHDL](../synthesis/legacy-ip-integration.md). Every source is translated into the same compiler format, [MLIR](../reference/glossary.md#mlir), so the later steps work the same way whichever language the design came from.

<a id="simulation-backends"></a>

## Choose how to simulate

Start with the **Ruby interpreter**, which runs a component directly and needs no compiler. When you want an independent check or more speed, run the same [test inputs](../basics/testing-with-rspec.md) through a compiled model. [Frontends and backends](../architecture/frontends-and-backends.md) compares the engines and what each one needs.

The circuits embedded in these pages are precompiled and run in your browser, so to change a circuit you need to edit the Ruby source locally. A good next step is [Build your first circuit](../installation/first-circuit.md), which adds a clock, an enable and a reset.

**Reference** · [Compiler API](../reference/compiler.md) · [Simulation API](../reference/simulation.md) · [Glossary](../reference/glossary.md)
