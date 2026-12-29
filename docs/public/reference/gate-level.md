---
title: "Gate netlists and parallel simulation"
tags:
  - reference
  - synthesis
  - simulation
---

`CIRCT::Synth::Lower` turns a verified design into numbered one-bit connections, combinational gates and state cells. The netlist simulator stores independent tests in parallel lanes. For a first circuit, [lower a full adder](../synthesis/gate-synthesis.md) and [run all eight vectors](../simulation/gate-level-simulation.md).

## Ports and serialized netlists

In the [compiler workspace](../installation/dev-environment.md), save this example as `route.rb` and run `bundle exec ruby route.rb`. A two-input selector exposes the difference between the Ruby expression `mux(sel, b, a)` and the pin order on its gate.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/synth'

design = CIRCT.compile(CIRCT::HDL::Mux2, frontend: :ruby, top: 'Select')
ir = CIRCT::Synth::Lower.from_components(design, name: 'route')
gate = ir.gates.find { |g| g.type == :mux }
pins = %w[Select.a Select.b Select.sel].map { |name| ir.inputs.fetch(name).first }
raise 'mux pin order' unless gate.inputs == pins
raise 'output driver' unless ir.outputs.fetch('Select.y') == [gate.output]

File.write('route.netlist.json', ir.to_json)
copy = CIRCT::Synth::IR.from_json(File.read('route.netlist.json'))
raise 'lost output' unless copy.outputs.fetch(:'Select.y') == [gate.output]
p [copy.name, copy.net_count, copy.schedule]
```

`top:` supplies the port prefix. `name:` labels the netlist. The [IR](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/ir.rb) maps each port to an array of net IDs in increasing bit order, including one-element arrays for scalar ports. Newly lowered port maps have string keys. `IR.from_json` symbolizes the keys and reconstructs the cells. Its `clock_inputs` method infers the clock pins again.

For several already connected Ruby instances, pass the array to `Lower.from_components`. The [lowerer](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/lower.rb) uses each instance's name and unifies connected wire bits. Give the instances distinct names. Drive a connected input through its upstream source. A port name alone does not imply independent storage for that port.

`to_h` returns the netlist fields. `to_json` serializes them with lowercase gate names, including the schedule and inferred clock pins. A saved netlist can go directly to the gate runtime. Retain the verified bytecode too if the same circuit will run on a [word-level backend](./simulation.md).

## Gate operands

Each entry in `gates` has a `type`, ordered `inputs`, one `output` net and an optional constant `value`. A gate consumes and produces one bit **per lane**.

| Type | Inputs in order | Result |
| --- | --- | --- |
| `:and` | `a, b` | Both high |
| `:or` | `a, b` | At least one high |
| `:xor` | `a, b` | Different bits |
| `:not` | `a` | Inverted bit |
| `:buf` | `a` | Unchanged bit |
| `:const` | None | `value` equal to 0 or 1 |
| `:mux` | `low, high, select` | `low` when select is zero, `high` when it is one |

A many-input reduction needs a network of binary gates. Bit extraction and concatenation can reuse existing net IDs. A single output net can feed many consumers. The native loader checks gate arity and net and schedule indices before evaluation.

## Synthesis passes and ordering

The [synthesis adapter](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/synthesis.rb) runs `circt-opt` with `--convert-comb-to-synth` and a list of operations to preserve.

- Simple networks of AND, XOR, OR and select operations can keep those primitives.
- Arithmetic and comparisons normally pass through `--synth-lower-word-to-bits`. An AND-inverter graph can share terms between outputs.
- Acyclic integer logic also uses `--synth-lower-variadic` and `--synth-structural-hash`. Array update or transparent feedback muxes require special handling. The adapter retains these selectors and skips the passes that assume an acyclic integer graph.
- The [bit-vector adapter](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/bit_vectors.rb) resolves buses and cell controls. If an unsupported operation survives lowering, inspect its diagnostic and the source operation. State maintained solely by external Ruby code cannot appear in the synthesized circuit.

`schedule` is a list of zero-based **gate indices**. To trace a result, map each gate's output net back to its producer. Stop at an input, constant or state output. [Toposort.schedule](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/toposort.rb) starts with gates that have no gate predecessors, emits them, then releases gates whose final dependency has been emitted. If a cycle prevents a complete ordering, it returns the original index order. A complete-looking schedule therefore cannot establish that a combinational loop is valid. Use explicit state cells for feedback.

## Storage and clock edges

| Field | State transition |
| --- | --- |
| `dffs` | Each record stores one bit. On a rising edge of `clock`, copy `d` to `q` if `en` is absent or high. Otherwise hold. A record without a clock samples once per `tick`. |
| `rst`, `async_reset`, `reset_value` | An asserted reset takes priority over writes. A synchronous reset applies on the primary active edge. Asynchronous reset also applies during settling. |
| `initial_value` | Simulator initialization uses this bit when present, otherwise `reset_value`. |
| `other_writes` | Additional ports each have `d`, `en` and `clock`. On coincident edges the last enabled write to the same bit wins in each lane. |
| `sr_latches` | Each record has `s`, `r`, `en`, `q` and `qn`. Disabled latches hold. When enabled, reset clears with priority over set. With both inputs low the latch holds. `qn` complements `q`. |
| `clock_inputs` | The input net IDs reached by following clocks back through buffers and inversions. Inference stops at logic such as clock enables and at register outputs. |

Writable memory expands to storage bits and address decoding. Synchronous read data also needs state. A read sampling the same address as a write sees the pre-edge value. A combinational read sees the updated value after settling. A read-only image can lower to constants and selection logic. For large memories compare the cost with [RTL simulation](../simulation/rtl-simulation.md).

The [runtime](https://github.com/circtio/circt-runtime/blob/main/netlist/common/mod.rs) settles the schedule, latches and asynchronous resets. At an edge it samples active registers before updating any of their outputs. It settles again and checks for additional edges, such as a register output clocking another domain.

- `evaluate` settles and saves the current clock levels. Use it for combinational vectors and to establish the starting clock phase.
- `tick` normally pulses all inferred input clocks high then low. It processes transitions on both halves, including inverted clocks.
- Poking **any** recognized clock switches the simulator to explicit clock levels until `reset`. Drive low, call `evaluate`, drive high and call `tick`. Calling `evaluate` after driving high would record that level and lose the rising edge. Drive low and tick again before the next edge.
- `run_ticks(n)` repeats `tick` at fixed inputs. A clock held high in explicit mode produces no further rising edges.
- `reset` clears inputs, clock history and explicit mode. It initializes DFFs and sets latch complements high. Reapply stimulus and call `evaluate` before sampling combinational results. Driving a reset pin exercises the circuit's reset path separately.

## Bus values and lane masks

An eight-bit register in four lanes stores four different bytes. In the following test the enable mask selects lanes 0, 2 and 3. Lane 1 holds zero. The same four cases run independently against the Ruby component.

Build the interpreter with `bundle exec circt-native build gates interpreter`. Run this example with `bundle exec ruby register.rb`.

<!-- test:native -->
```ruby
require 'circt/components'
require 'circt/sim/gates'

design = CIRCT.compile(CIRCT::HDL::Register, frontend: :ruby, top: 'Reg')
ir = CIRCT::Synth::Lower.from_components(design)
data = [2, 3, 6, 255]
enables = 0b1101
sim = CIRCT::Sim::Native::Netlist::Simulator.new(ir, backend: :interpreter, lanes: 4)
begin
  sim.poke('Reg.rst', 0b1111)
  sim.tick
  sim.poke('Reg.rst', 0)
  sim.poke('Reg.d', data)
  sim.poke('Reg.en', enables)
  sim.tick
  masks = sim.peek('Reg.q')
  words = 4.times.map do |lane|
    masks.each_with_index.sum { |mask, bit| mask[lane] << bit }
  end
  raise 'lane unpacking' unless words == [2, 0, 6, 255]

  data.each_with_index do |byte, lane|
    reg = CIRCT::HDL::Register.new("reg_#{lane}")
    reg.set_input(:d, byte)
    reg.set_input(:en, enables[lane])
    [0, 1].each do |level|
      reg.set_input(:clk, level)
      reg.propagate
    end
    raise "lane #{lane}" unless reg.get_output(:q) == words[lane]
  end
  p masks

  sim.poke('Reg.clk', 0)
  sim.evaluate
  sim.poke('Reg.en', 0b1111)
  sim.poke('Reg.d', [0, 0, 0, 0])
  sim.poke('Reg.clk', 0b1000)
  sim.tick
  held = [0, 5, 4, 0, 0, 0, 0, 0]
  raise 'explicit lane clock' unless sim.peek('Reg.q') == held
  sim.poke('Reg.d', [255] * 4)
  sim.run_ticks(3)
  raise 'extra edge' unless sim.peek('Reg.q') == held
ensure
  sim.close
end
```

After the first data write, `peek('Reg.q')` returns `[8, 13, 12, 8, 8, 8, 8, 8]`. Only lane 3 has bit zero set, so the first mask equals eight. Lanes 0, 2 and 3 have bit one set, giving the second mask of thirteen.

The explicit clock mask then raises only lane 3. It captures zero, leaving the bytes `[2, 0, 6, 0]`. Three more ticks leave those bytes unchanged because the clock levels stay fixed.

| Native call | Data layout |
| --- | --- |
| `poke(name, integer)` | A mask with one bit per lane. The runtime applies the mask to every bit of the port and repeats its low 64 bits for each group of 64 lanes. |
| `poke(name, array)` | One unsigned value per lane, including for a single-lane bus. The native interface takes the low 64 bits of each element. Missing lanes receive zero and extra elements are ignored. |
| `peek(name)` | One integer mask for a one-bit output. A wider output returns an array of masks, bit zero first. The Ruby wrapper joins multiple 64-bit groups into one integer per output bit. |

For a single test of an eight-bit bus use `[5]`. A scalar `5` selects lanes 0 and 2 on **every** bit of the bus. For more than 64 lanes with distinct inputs, use the array form even on a one-bit port.

## Runtime selection and inspection

`CIRCT::Sim.gate_level(design, backend: :interpreter, lanes: 64)` lowers and starts a simulator in one call. This convenience method accepts an explicit interpreter, JIT or compiler. For `backend: :auto`, SIMD selection or a precomputed netlist, pass the IR or its JSON string to [`CIRCT::Sim::Native::Netlist::Simulator.new`](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-gates/lib/rhdl/sim/native/netlist/simulator.rb). Loading saved JSON skips synthesis.

| Requested backend | `backend` result | Capacity |
| --- | --- | --- |
| `:interpreter` | `:interpret` | Up to 64 lanes |
| `:jit` | `:jit` | Up to 64 lanes |
| `:compiler` | `:compile` | Up to 64 scalar, 256 AVX2 or 512 AVX-512 lanes on a supported host |
| `:auto` | Selected engine | Tries installed compiler, JIT and interpreter in that order |

The default is the interpreter with 64 lanes. Automatic SIMD selection on the compiler uses scalar mode up to 64 lanes. The compiler also accepts `simd: :auto`, `:scalar`, `:avx2` or `:avx512`. `simd_mode` reports the selected mode. The wrapper invokes compiler setup on construction. Check `compiled?` and `generated_code` on a compiling backend. Use `input_names`, `output_names` and `stats` to check the port map and record `lanes`, `gate_count`, `dff_count` and `net_count`. Always call `close` on native simulators.

If no matching native library is installed, construction raises `LoadError`. For an explicit Ruby reference evaluator use `CIRCT::Sim::Native::Netlist::RubySimulator.new(ir, lanes: 4)`. Its integer masks use Ruby's arbitrary precision. Compare common widths and lane counts when checking parity across engines.

## Batch coverage and verification

`bundle exec circt gates --stats` measures the current [batch](https://github.com/circtio/circt-rb/blob/main/gems/circt-cli/lib/rhdl/cli/config.rb). Its 53 entries cover the 13 gates and bitwise operators, 12 sequential components, 10 arithmetic components, 16 routing and bit-manipulation components, the instruction decoder and the eight-bit CPU. See [component behavior](./components.md) and the [pin tables](../components/index.md). Lower other designs individually to test the operations and state they require.

`--export` writes JSON and summaries under `export/gates`. `--simcpu` exports the example datapath. `--clean` removes gate exports. A change in width, passes or compiler version can change the logical counts. The two-state model has no unknown or high-impedance value and no wire delays. Physical cost and timing require [mapping and routing](../synthesis/fpga-workflows.md).

For a discrepancy, reduce to one lane, align clock phases and initialization, then compare each output at each step. The [state tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/netlist/state_parity_spec.rb) exercise storage timing. The [clock tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/netlist/clock_parity_spec.rb) exercise domain transitions. From the workspace run `bundle exec rspec spec/rhdl/codegen/netlist_design_spec.rb spec/rhdl/codegen/gate_level_equivalence_spec.rb`. The separate `spec/rhdl/codegen/export_verilog_spec.rb` checks generated HDL with Icarus Verilog. For throughput comparisons, record the engine, lane count and circuit with the [benchmark results](./performance.md#benchmarks).

## Runtime sources

Set `RHDL_DUMP_NETLIST=1` during lowering to retain `tmp/netlists/<name>.json`. Compare named port maps, [primitive types](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/primitives.rb), state cells and schedule before attributing a difference to an evaluator. Use a distinct name for each lowering to keep earlier dumps.

The native [interpreter](https://github.com/circtio/circt-runtime/blob/main/netlist/netlist_interpreter/src/lib.rs), [JIT](https://github.com/circtio/circt-runtime/blob/main/netlist/netlist_jit/src/lib.rs) and [compiler](https://github.com/circtio/circt-runtime/blob/main/netlist/netlist_compiler/src/lib.rs) supply different combinational evaluators. They share the [netlist loader, lane packing and state transition logic](https://github.com/circtio/circt-runtime/blob/main/netlist/common/mod.rs). If all three agree on combinational results but diverge from Ruby after a clock, inspect the inferred clock pins and active edges first.
