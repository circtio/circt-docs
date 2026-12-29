---
title: "Installation"
---

Install the Ruby interpreter from RubyGems or run it from a source checkout. Verilog export requires the compiler. A compiled simulation also requires an engine for the target platform.

| Task | Dependencies | Guide |
| --- | --- | --- |
| Inspect a precompiled model | A browser with WebAssembly | [Browser simulator](../simulation/browser-simulation.md) |
| Run a component test | Ruby 3.1 or later and `circt-dsl` | [Getting started](./getting-started.md) |
| Verify register timing | Ruby and `circt-dsl` | [Register enable and reset](./first-circuit.md) |
| Load a board, debugger or compiler API | The `circt` SDK and any required board gems | [Ruby SDK](./ruby-sdk.md) |
| Develop the SDK from source | Git with symlinks and Ruby | [Source checkout](./getting-started.md#get-the-workspace) |
| Generate Verilog or simulate compiled hardware | The pinned compiler and any required engine | [Development environment](./dev-environment.md) |

For existing RHDL projects, check [API changes and artifact compatibility](../introduction/migration.md) before upgrading.

**Reference** · [Command-line options](../reference/cli.md)
