---
title: "Simulation"
tags:
  - simulation
---

Simulating a circuit means running it in software to see how it behaves. Begin with the Ruby interpreter, which needs no compiler. Compile the design when you want more speed, an independent check or a complete running system.

| What you want to do | How |
| --- | --- |
| Check logic that has no clock | Run [test vectors](../basics/testing-with-rspec.md) in Ruby |
| Replay a sequence of clock cycles | [Save and restore a snapshot in IRB](./interactive-graphs.md) |
| Check what a register does on each clock edge | [Simulate a compiled circuit](./rtl-simulation.md) |
| Look inside a running processor or computer | Use the [browser simulator](./browser-simulation.md) |
| Stop when a signal changes | Set a [breakpoint](../tools/debugging.md) |
| Run many input combinations at once, or check a gate netlist | [Simulate a circuit as gates](./gate-level-simulation.md) |
| Make a simulation faster | [Measure and improve speed](./performance-tuning.md) |

For a first look at a whole processor, open [CPU8](https://circt.io/simulator/?runner=cpu) in the browser and follow its [six-instruction program](../showcase/8bit-cpu.md).

**Reference** · [Simulation API](../reference/simulation.md)
