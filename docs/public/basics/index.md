---
title: "Ruby hardware basics"
tags:
  - basics
  - ruby
---

These guides cover what you need to write and test your own components. Read them in order if you are new to the toolkit. If you haven't run a circuit yet, start with [Build your first circuit](../installation/first-circuit.md).

| Guide | What you learn |
| --- | --- |
| [Ruby DSL basics](./ruby-dsl-fundamentals.md) | Define a component, give it parameters and describe its logic |
| [Signals, widths and signed values](./signals-and-types.md) | Keep a carry bit, combine signals and work with negative numbers |
| [Ports and interfaces](./ports-and-interfaces.md) | Connect components to each other and group related signals |
| [Typed generators and ready/valid ports](./typed-generators.md) | Migrate arithmetic, build a buffered adder and test it across simulators |
| [Test circuits with RSpec](./testing-with-rspec.md) | Check every input combination and run the checks as a test suite |

Before writing a part yourself, check the [component library](../components/index.md), which already has gates, registers, memory and controllers. The [setup instructions](../installation/getting-started.md#run-the-examples) explain how to run the examples.

**Reference** · [Ruby DSL reference](../reference/ruby-dsl.md)
