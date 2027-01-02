# Resume a Ruby circuit in Node

A four-bit counter wraps around after 15. Run it for 13 cycles in IRB,
save its state, then advance six more cycles in Node. Both shells use the
same Rust interpreter in their own process. They share two pieces of data
through a file.

* The **graph** describes the ports, connections and registers.
* The **snapshot** records the state of that exact graph, including the
  clock level. A fresh simulation of the graph would start at zero.

## Build the source preview

Use a working copy of the [workspace](https://github.com/circtio/circt-workspace)
on the `codex/portable-graph` branch with the pinned packages checked out.
These commands use the source packages. The graph interpreter is separate
from the `0.2.0.pre.1` RubyGems release.

You need Ruby with Bundler, Node.js 20.6 or later with its headers, a C
compiler and stable Rust on Linux or macOS. Run these commands from the
workspace root. After the build, neither shell needs the CIRCT tools.

```sh
bundle install
bundle exec rake 'native:build[graph]' 'native:check[graph]'
cd packages/circt-js
npm ci --offline --ignore-scripts
npm run build:graph
irb -I../../lib
```

## Pause in IRB

Paste the following into IRB. The first clock pulse applies reset.
The next 13 pulses increment the register. The block closes the simulation
after writing `counter-session.json` in the current directory.

```ruby
require 'circt/graph_interpreter'
require 'json'

class Counter < CIRCT::Component
  clocked!
  output :count, uint(4)
  behavior do
    n = reg(:n, uint(4), init: 0)
    n <= n.add_wrap(1)
    count <= n
  end
end

graph = Counter.elaborate.native_graph
CIRCT::GraphInterpreter.open(graph) do |dut|
  dut.poke(:reset, 1).step
  dut.poke(:reset, 0).step(cycles: 13)
  p dut.peek(:count) # 13
  File.write('counter-session.json', JSON.generate(graph: graph, state: dut.snapshot))
end
```

## Resume in Node

Exit IRB with `exit`, then start `node` in the same directory. Enter the
imports one line at a time. Restoring the snapshot puts 13 in the register
before the first call to `step`. The sequence is 14, 15, 0, 1, 2, 3.

```js
const { openGraph } = await import('@circt/circt')
const { readFileSync } = await import('node:fs')
const saved = JSON.parse(readFileSync('counter-session.json', 'utf8'))
const dut = openGraph(saved.graph)
dut.restore(saved.state)
console.log(dut.peek('count')) // 13n
dut.step(6)
console.log(dut.peek('count')) // 3n
dut.close()
```

Node returns a BigInt, written with an `n` suffix, so even wide ports are
exact. A signal with an unknown value reads as `null` in Node and `nil` in
Ruby. Call `close()` when you finish with a session.

## Build the circuit directly in JavaScript

In the same Node session, make a new counter. This one is a generator
with a width parameter. It runs without Ruby or the saved file.

```js
const { defineModule, elaborate, uint } = await import('@circt/circt')
const Counter = defineModule('Counter', { bits: 4 }, (m, { bits }) => {
  const { clock, reset } = m.clocked()
  const n = m.reg('n', uint(bits), { clock, reset, init: 0 })
  n.connect(n.addWrap(1))
  m.output('count', uint(bits), n)
})
const local = openGraph(elaborate(Counter))
local.poke('reset', true).step()
local.poke('reset', false).step(19)
console.log(local.peek('count')) // 3n
local.close()
```

Try `elaborate(Counter, { bits: 5 })` in a fresh session. The result after
19 pulses is now `19n`. Reuse a snapshot only with its original graph.
Changing the width or even rebuilding the same circuit from another
source can change its identity. Retain the graph alongside the snapshot
if you want to resume later. You can delete `counter-session.json` after
this exercise.

## Select a simulator in Ruby

With `require 'circt'` or `require 'circt/graph_interpreter'` in the source
checkout, `Counter.new.backend` reports `:graph`. Hardware runs in Rust.
A component with a Ruby callback that supplies its simulation behavior
runs in Ruby. A missing native library or unsupported hardware operation
raises an error. Use `Counter.new(backend: :ruby)` to compare against the
[reference interpreter](../public/installation/ruby-sdk.md#install-the-standalone-interpreter).
A raw graph session always runs in Rust.

The [compiled simulator](../public/simulation/rtl-simulation.md) uses a separate runtime model.
The [browser simulator](../public/simulation/browser-simulation.md) continues to use binaries
built from the Ruby designs.
