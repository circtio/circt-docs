---
title: "Compiler architecture"
tags:
  - architecture
  - compiler
---

You don't need these pages to design a circuit. Read them if you want to understand what happens when a component is compiled, find out why a compilation failed, or extend the toolkit.

Four words appear throughout.

| Word | Meaning |
| --- | --- |
| **Frontend** | Reads one kind of input, such as Ruby or Verilog |
| **Design** | A selected top module, verified hardware MLIR bytecode and source information |
| **Model** | A design prepared for one particular simulator |
| **Session** | One run of a model, with its own register and memory values |

Start with [How a design is compiled](./compilation-pipeline.md), which follows a circuit through all of these.

| What you want to do | Guide |
| --- | --- |
| See each step from Ruby to a running model | [How a design is compiled](./compilation-pipeline.md) |
| Use Rust or call the C API from another language | [Use the native compiler](./custom-frontends.md#use-the-native-compiler) |
| Read the compiler's version of your circuit | [Read a compiled design](./circt-ir-overview.md) |
| Look at a single compiler step | [Dialects and passes](./dialects-and-passes.md) |
| Compare the input formats and simulators | [Frontends and backends](./frontends-and-backends.md) |
| Save a compiled model and use it elsewhere | [Compiled models and other build files](./artifacts.md) |
| Compile from your own input format | [Write a compiler frontend](./custom-frontends.md) |
| Connect your own simulator | [Write a simulation backend](./backend-plugins.md) |

The examples need the [compiler](../installation/dev-environment.md). The [glossary](../reference/glossary.md) explains other terms you may meet.

**Reference** · [Compiler API](../reference/compiler.md)
