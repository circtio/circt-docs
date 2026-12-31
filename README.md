# CIRCT developer guides

This repository is the source for [circt.io/docs](https://circt.io/docs/).
The [workspace](https://github.com/circtio/circt-workspace) pins the guides
alongside the SDK, compiler, simulation engines and applications they describe.

| Reader | Entry point |
| --- | --- |
| Building a circuit in Ruby | [Guides](docs/public/index.md) · [Install](docs/public/installation/getting-started.md) · [Build your first circuit](docs/public/installation/first-circuit.md) |
| Checking an API, port or clock edge | [Technical reference](docs/public/reference/index.md) · [Component library](docs/public/components/index.md) |
| Debugging a system | [Processors and systems](docs/public/reference/index.md#processors-and-systems) · [Web simulator](docs/public/reference/web-simulator.md) · [Articles](https://circt.io/blog/) |
| Integrating a language | [Native compiler in Rust and C](docs/contributing/native-core.md) · [Ruby frontend registration](docs/public/architecture/custom-frontends.md) |
| Working on the toolchain | [Contributor procedures](docs/contributing/index.md) · [Documentation map](docs/contributing/coverage.md) |

Only [docs/public](docs/public/) is published as documentation. The site
repository owns navigation, the books, rendering and interactive embeds.
Use the site to run the circuits embedded in these guides.

## Follow a design through the compiler

```mermaid
flowchart TD
  Ruby["Ruby component"] --> Ref["Ruby reference interpreter"]
  Ruby --> ABI["Construction batch via C ABI"]
  ABI --> Builder["Rust builder"]
  Client["Rust frontend"] --> Builder
  Builder --> FIR["FIRRTL circuit with source locations"]
  External["External FIRRTL"] --> FIR
  FIR --> Lower["firtool parser and isolated CIRCT passes"]
  Lower --> MLIR["HW / Comb / Seq MLIR text or bytecode"]
  Direct["Hardware MLIR frontend"] --> MLIR
  HDL["Verilog, SystemVerilog and staged VHDL"] --> Tools["circt-verilog, GHDL and host passes"]
  Tools --> MLIR
  MLIR --> Check["CIRCT verification and typed inspection"]
  Check --> Design["Verified design, selected top and source locations"]
  SVSource["Verilog or SystemVerilog"] --> Facts["Moore and Slang"]
  Facts --> Report["Rust recovery plan"]
  External --> Report
  Design --> Report
  Report --> Raise["Print editable Ruby"]
  Raise --> Ruby
  Design --> Synth["CIRCT synthesis and gate lowering"]
  Synth --> Lanes["Gate simulator"]
  Design --> Rust["Typed lowering to RHDP"]
  Rust --> Native["Rust interpreter, JIT or compiler"]
  Design --> Arc["Arcilator and LLVM"]
  Design --> SV["firtool SystemVerilog"]
  SV --> V["Verilator"]
  Design --> Custom["Custom build and open adapter"]
  Native --> Session["Simulation session"]
  Arc --> Session
  V --> Session
  Custom --> Session
  Ref --> Pins["Shared pin vectors"]
  Session --> Pins
  Native --> Wasm["WebAssembly builds"]
  Arc --> Wasm
  V --> Wasm
  Wasm --> Worker["Web simulation worker"]
  Worker --> UI["Display, controls and visualizer"]
  UI --> Desktop["Desktop bundle"]
```

The [native compiler](docs/public/architecture/compilation-pipeline.md) accepts a typed construction batch, FIRRTL or hardware MLIR. It also compiles HDL directly. To preserve editable parameters, [raise source](docs/public/reference/import.md#generate-ruby-from-source) before lowering.
Compiling a new design requires the pinned CIRCT release. A saved model can run
with the corresponding runtime and compatible target. The
[artifact contracts](https://github.com/circtio/circt-contracts) describe model identity,
debug information and the binary execution plan used by Rust.

## Run a different frontend on the same backends

The [Ruby emitter](examples/frontend.rb) generates a four-bit inverter
and checks all 16 input values. From the workspace root, after
[compiler and native setup](docs/public/installation/dev-environment.md), run

```sh
bundle exec ruby packages/circt-docs/examples/frontend.rb interpreter
```

Pass `jit`, `compiler`, `arcilator` or `verilator` to test another adapter.
See the [frontend instructions](docs/public/reference/compiler.md#add-a-frontend)
and [integration fixtures](docs/contributing/experimental-frontends.md).

## Add a backend

Follow the [backend guide](docs/public/architecture/backend-plugins.md) to
register a builder, create a model and implement independent runtimes.
The [session reference](docs/public/reference/simulation.md#session-methods)
defines the operations readers can use on that backend.

## Decide what to test

See [verification](docs/contributing/verification.md) for the reference
interpreter, cross-backend tests, integration sources and CI commands.

## Check the guides

Run `ruby --disable-gems test/links.rb` here for local links, anchors and
publication boundaries. Run `ruby packages/circt-docs/test/links.rb .`
from the workspace root to include the pinned projects and their READMEs.

For preview and release instructions see [publishing the guides](docs/contributing/index.md#publishing-the-guides).
