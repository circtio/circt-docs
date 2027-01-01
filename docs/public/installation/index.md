---
title: "Installation"
---

What you need to install depends on what you want to do. To write and test circuits in Ruby, one gem is enough. Exporting Verilog also needs the compiler, and compiled simulation needs an engine for your platform.

If you are new here, start with [Getting started](./getting-started.md).

| What you want to do | What you need | Guide |
| --- | --- | --- |
| Try a ready-made circuit | A browser with WebAssembly | [Browser simulator](../simulation/browser-simulation.md) |
| Write and test a circuit | Ruby 3.1 or later and `circt-sim-ruby` from the workspace, or `circt-dsl` in the published preview | [Getting started](./getting-started.md) |
| Add a clock, enable and reset | The same | [Build your first circuit](./first-circuit.md) |
| Use the component library, boards or debugger | The `circt` gem, plus `circt-examples` for boards | [Ruby SDK](./ruby-sdk.md) |
| Work on the SDK itself | Git with symbolic links, and Ruby | [Get the workspace](./getting-started.md#get-the-workspace) |
| Export Verilog or simulate compiled hardware | The compiler, plus an engine for simulation | [Development environment](./dev-environment.md) |

If you already have a project that uses RHDL, read [Migrate from RHDL](../introduction/migration.md) before upgrading.

**Reference** · [Command-line reference](../reference/cli.md)
