---
title: "Simulation"
tags:
  - simulation
---

Use the Ruby interpreter to test a component directly. Compile the design to compare signal values across engines, inspect a gate netlist or run a complete board.

| Task | Method |
| --- | --- |
| Verify combinational logic | Run [input vectors](../basics/testing-with-rspec.md) against the Ruby component |
| Check register timing | [Evaluate and commit](./rtl-simulation.md) each clock transition |
| Compare a synthesized netlist with RTL | Run [gate-level simulation](./gate-level-simulation.md) over multiple vectors in parallel |
| Locate a bus transaction | Inspect [browser traces](./browser-simulation.md) or set a [breakpoint](../tools/debugging.md) |
| Measure execution time | Separate setup costs from [steady-state simulation](./performance-tuning.md) |

The [CPU8 regression](../showcase/8bit-cpu.md) checks a six-instruction program. Use the [CPU8 simulator](https://circt.io/simulator/?runner=cpu) to inspect the individual bus cycles.

**Reference** · [Simulation semantics](../reference/simulation.md)
