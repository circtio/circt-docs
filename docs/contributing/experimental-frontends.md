# Frontend integration tests

These fixtures exercise the compiler boundary in the [workspace](https://github.com/circtio/circt-workspace). The [public guides](../public/index.md) use the Ruby SDK. Release status and installation procedures for experimental clients belong to their source repositories.

## Test a JavaScript generator in Node

Follow [the interactive graph walkthrough](./graph-exchange.md)
for the JavaScript DSL, the Rust graph interpreter and a snapshot shared
between IRB and Node. From `packages/circt-js` run `npm test` for the SDK
and `npm run test:graph` for native sessions. From the adjacent
`circt-js-examples` checkout, run `npm ci --offline --ignore-scripts`
after building the SDK, then `npm run test:graph`. These examples run
without Ruby. The comparison against Ruby generators runs separately.

## Compile and simulate in Node.js

The [JavaScript SDK](https://github.com/circtio/circt-js) accepts MLIR text
or bytecode. Use Node.js 20 or later. Put `circt-opt` and `arcilator` from
[firtool-1.162.0](https://github.com/llvm/circt/releases/tag/firtool-1.162.0)
on `PATH`. The npm packages use these local programs. They run independently
of the Ruby workspace.

Use the source preview. npm links the three local packages from the locked workspace.

```sh
git clone https://github.com/circtio/circt-js.git
cd circt-js
npm ci --offline --ignore-scripts
```

Save this as `sample.mjs` in the checkout root and run `node sample.mjs`. The testbench emits
an eight-bit value named `answer`. Arcilator runs native code, so only
run trusted testbenches.

```js
import { compileMLIR, simulate } from '@circt/circt';

const bytecode = await compileMLIR(`func.func @main() {
  %value = arith.constant 42 : i8
  arc.sim.emit "answer", %value : i8
  return
}`);
const { samples } = await simulate(bytecode);
console.log(samples); // [{ name: 'answer', value: 42n }]
```

The umbrella pins the compiler client `@circt/core` and the simulator
`@circt/sim`. Within the workspace you can import either package separately.
For a clocked design, follow the [JavaScript counter](https://github.com/circtio/circt-js-examples)
through reset, rising edges and wraparound. That project uses the SDK
checkout and can run offline once the native tools are installed.

## External emitter and backend

Run the following check from the workspace root after [building native extensions](../public/installation/dev-environment.md#build-the-native-simulation-engines). It registers a process-local emitter and execution backend.

Try the [JavaScript adder](https://github.com/circtio/circt-workspace/blob/main/examples/frontends/adder.mjs) with the
[truth table backend](https://github.com/circtio/circt-workspace/blob/main/examples/backends/truth_table.rb) from the checkout.

```ruby
require 'rhdl'
require 'open3'
require_relative 'examples/backends/truth_table'

compiler = RHDL::Codegen::CIRCT::Compiler.new
compiler.register(:js) do |bits, **|
  mlir, status = Open3.capture2e('node', 'examples/frontends/adder.mjs', bits.to_s)
  raise mlir unless status.success?
  mlir
end
design = compiler.compile(3, frontend: :js)
registry = RHDL::Sim::Backends.new
registry.register(:table, TruthTable::Builder.new, capabilities: [:signals])
RHDL::Sim::Session.open(design, backend: :table, registry: registry) do |sim|
  sim.poke(:a, 7).poke(:b, 6).evaluate.expect(:sum, 13)
end
```

The sample tabulates a small combinational circuit with the Rust interpreter
at build time. Its saved model runs in Ruby. For larger designs choose a
built-in backend from `:interpreter`, `:jit`, `:compiler`, `:arcilator` or
`:verilator`. To reuse that same JS frontend, pass the same `design` to
`RHDL::Sim::Session.open(design, backend: :interpreter)` with a block.

## Conformance

The [Rust frontend](https://github.com/circtio/circt-rs) and [JavaScript counter](https://github.com/circtio/circt-js-examples/blob/main/counter.mjs) also consume the [shared edge vectors](https://github.com/circtio/circt-conformance). Run `bundle exec rake packages:matrix` from the workspace with the [required tools](https://github.com/circtio/circt-workspace/blob/main/packages/circt-workspace/README.md) installed. Compare the same inputs, reset and clock phases on each backend. For a new emitter verify its multi-root selection, operation locations, source digests and stale hint handling separately.

For the public extension API, see [frontend registration](../public/architecture/custom-frontends.md) and the [backend builder and runtime](../public/architecture/backend-plugins.md).
