---
title: "Developer tools"
tags:
  - tools
---

The CLI, Ruby test API and browser simulator operate on different stages of a design. Use a Ruby test to reproduce a failing input, a probe to identify the first incorrect signal and a compiled model to verify the fix across backends.

| Task | Guide |
| --- | --- |
| Inspect a component, run a board or export Verilog | [Command-line reference](./cli.md) |
| Pause on a signal change or record a waveform | [Debugging, probes and VCD](./debugging.md) |
| Render a component hierarchy and trace a connection | [Diagrams and visualizer](./diagrams.md) |
| Embed a compiled model and export samples as CSV | [Circuit embeds](./embedding.md) |
| Package the simulator and Ruby terminal | [Desktop simulator](./desktop.md) |
| Run scoped regression suites and compare backends in CI | [Verification and conformance](./verification.md) |
| Give a coding agent the steps to build, debug and verify a design | [Agent instructions](./coding-agents.md) |

The [Ruby SDK](../installation/ruby-sdk.md) lists package entry points for local programs. The [browser simulator](../simulation/browser-simulation.md) runs precompiled [system models](../showcase/index.md).

**Reference** · [Tools and debugging](../reference/index.md#tools-and-debugging)
