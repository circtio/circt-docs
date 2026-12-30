---
title: "Compiler architecture"
tags:
  - architecture
  - compiler
---

The Ruby frontend elaborates components and emits [FIRRTL](../reference/compiler.md#compile-firrtl). CIRCT lowers that circuit into hardware MLIR. A **design** contains a verified circuit and its selected top module. A **model** targets one simulator backend. A **session** holds one execution's register and memory state.

| Task | Guide |
| --- | --- |
| Inspect modules, signals and types | [CIRCT and MLIR](./circt-ir-overview.md) |
| Compile a Ruby component and identify a failing stage | [Compilation pipeline](./compilation-pipeline.md) |
| Analyze a transformation in isolation | [Dialects and passes](./dialects-and-passes.md) |
| Select a compiler input and simulation engine | [Frontends and backends](./frontends-and-backends.md) |
| Save a design, model or source map | [Artifacts and caching](./artifacts.md) |
| Register another compiler input format | [Custom frontends](./custom-frontends.md) |
| Integrate another simulator | [Backend plugins](./backend-plugins.md) |

After [installing the compiler](../installation/dev-environment.md), inspect the five-bit inverter in [CIRCT and MLIR](./circt-ir-overview.md). The [RTL simulation guide](../simulation/rtl-simulation.md) covers model execution.

**Reference** · [Compiler API](../reference/compiler.md)
