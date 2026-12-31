---
title: "Introduction"
---

These pages explain what the toolkit does and why you might describe hardware in Ruby. Each one is built around a small circuit you can run.

A Ruby component defines a circuit's ports, logic and state. A **testbench** is the ordinary Ruby code that drives the circuit's inputs and checks its outputs. The same checks can run against the Ruby component and against a compiled simulation model, so you can tell whether compilation changed the behavior.

- [What is CIRCT?](./what-is-circt.md) introduces components, the compiler and the simulation engines.
- [Generate circuit variants with Ruby](./why-ruby-for-hardware.md) builds two counters of different widths from one definition.
- [Convert between Ruby and Verilog](./circt-vs-traditional-hdl.md) exports a multiplexer to Verilog, imports it again and checks that nothing changed.
- [Migrate from RHDL](./migration.md) maps older API names to the current ones.

To try the examples, follow [Getting started](../installation/getting-started.md). If you would rather start in a browser, [try a circuit](https://circt.io/#examples) on the homepage. If hardware is new to you, the book [Building Digital Logic](https://circt.io/books/digital-logic/) begins with a single gate.

**Reference** · [Technical reference](../reference/index.md) · [Glossary](../reference/glossary.md)
