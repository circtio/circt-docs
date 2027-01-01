---
title: "Glossary"
tags:
  - reference
---

Short explanations of the terms used in this documentation. The links lead to a page with more detail.

## Names

### CIRCT

The toolkit that this documentation describes. You use it to design hardware in Ruby, simulate it and convert it to other formats. See [What is CIRCT?](../introduction/what-is-circt.md)

### LLVM CIRCT

The compiler project that this toolkit is built on. The name is the same because the toolkit grew around it. Where this documentation means the compiler project, it always says "LLVM CIRCT".

### RHDL

The former name of the toolkit. You still see it in the names of some files, settings and classes, such as `RHDL_DUMP_NETLIST`. See [Migrate from RHDL](../introduction/migration.md).

## Hardware

### Clock edge

The moment when a clock signal changes. Most circuits store new values on the *rising* edge, when the clock goes from 0 to 1. See [Registers, counters and clock edges](../components/sequential-logic.md).

### Combinational logic

A circuit without memory. Its outputs depend only on the current inputs. See [Combinational logic](../components/combinational-logic.md).

### Component

One part of a design, with inputs and outputs. In Ruby, it's a class. Verilog calls it a module.

### FPGA

A chip whose circuit can be changed. You can use one to run your own design as real hardware. See [Run a design on an FPGA](../synthesis/fpga-workflows.md).

### HDL

Hardware description language: a language for describing circuits, such as Verilog, SystemVerilog or VHDL.

### Latch

A circuit that stores a value for as long as a signal is on, and not only at a clock edge. Latches often appear by mistake, when a value isn't set in every case.

### Multiplexer (mux)

A circuit that chooses one of several inputs.

### Port, pin

An input or output of a component. Both words mean the same here.

### Register, flip-flop

A circuit that stores a value at a clock edge. A flip-flop stores one bit, and a register stores one or more.

### Reset

An input that returns a circuit to a known state. A *synchronous* reset waits for the clock edge. An *asynchronous* one takes effect at once.

### RTL

Register transfer level: a description of a circuit in terms of registers and the logic between them. Verilog and the Ruby code in this documentation are usually written at this level.

### Sequential logic

A circuit that stores values, so that its outputs also depend on what happened before.

## Compiler

### Design

The result of compiling a component. It has been checked, and you can simulate or export it. See [How a design is compiled](../architecture/compilation-pipeline.md).

### Dialect

A set of operations in [MLIR](#mlir). Hardware designs mainly use `hw` for modules and ports, `comb` for logic and `seq` for registers and memories. See [Dialects and passes](../architecture/dialects-and-passes.md).

### DSL

Domain-specific language: extra Ruby methods, such as `input` and `sequential`, for describing hardware. See [Ruby DSL basics](../basics/ruby-dsl-fundamentals.md).

### Elaboration

The first step of compiling. Your Ruby code runs, and the result is a circuit with fixed sizes and connections.

### FIRRTL

A hardware description that preserves modules, registers, memories and aggregate types. The native builder emits FIRRTL from Ruby components. Chisel can emit a higher-level form called CHIRRTL. See [Export FIRRTL](./export.md#export-firrtl).

### Frontend

The part of a compiler that reads a language, such as Ruby or Verilog.

### Lowering

Converting a design to a simpler form, closer to real hardware. Turning an addition into gates is an example.

### MLIR

The format that the compiler uses to store designs. It can be saved as text (`.mlir`) or in a smaller binary form called *bytecode*. See [Read a compiled design](../architecture/circt-ir-overview.md).

### Netlist

A circuit written as a list of gates and their connections. See [Gate netlists and simulation](./gate-level.md).

### Pass

One step of the compiler that changes or checks a design.

### Raising

The opposite of lowering: creating Ruby code from a compiled design. See [Importing HDL as Ruby](./import.md).

### Source map

Information that connects each part of a compiled design with the line of code it came from.

### Synthesis

Converting a design to gates or to the building blocks of an FPGA. See [Gate synthesis](../synthesis/gate-synthesis.md).

### Top

The outermost component of a design, which contains all the others.

## Simulation

### ABI

Application binary interface: the rules by which a simulator calls a compiled model. If the ABI versions differ, the model can't be loaded, and you have to compile it again.

### Arcilator

A simulator that belongs to LLVM CIRCT.

### Engine, backend

A program that runs a simulation. You can run the same design on several, for example to compare them. See [Choose an engine](./performance.md#choose-an-engine).

### Interpreter, JIT, compiler

Three kinds of engine. An interpreter starts at once but runs slowly. A JIT ("just in time") creates machine code when it starts. A compiler creates a machine code library in advance, which takes longest to start and runs fastest.

### Lane

One of many copies of a circuit that the gate simulator runs at the same time. See [How values are packed](./gate-level.md#how-values-are-packed).

### RHDP

The file format for a model that the native engines or the web simulator can run. These files end in `.rhdp`. See [Compiled models and other build files](../architecture/artifacts.md).

### Session

A running simulation of a design. You use it to set inputs, move the clock and read outputs. See [Session methods](./simulation.md#session-methods).

### Test vector

A set of input values together with the expected outputs. See [Test circuits with RSpec](../basics/testing-with-rspec.md).

### Testbench

A program that sets the inputs of a circuit and checks its outputs. In this toolkit, you usually write it in Ruby with RSpec.

### Trace, waveform

A recording of how signals change over time.

### VCD

Value change dump: a common file format for recordings. You can open VCD files with a waveform viewer such as GTKWave. See [Debug a circuit](../tools/debugging.md).

### Verilator

A free simulator that converts Verilog to a fast C++ program.
