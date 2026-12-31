---
title: "Gate netlists and simulation"
tags:
  - reference
  - synthesis
  - simulation
---

A **netlist** is a circuit reduced to single-bit gates and flip-flops. This page describes the format, how the gate simulator runs it and how to read the results.

For an introduction, first [turn an adder into gates](../synthesis/gate-synthesis.md) and then [simulate it](../simulation/gate-level-simulation.md). All the examples need the [compiler](../installation/dev-environment.md).

<a id="ports-and-serialized-netlists"></a>

## Create and save a netlist

`CIRCT::Synth::Lower.from_components` converts a design to gates. This example does it for a circuit that chooses between two inputs, and then saves and reloads the netlist. Save it as `route.rb` and run `bundle exec ruby route.rb`.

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

```text
["route", 4, [0]]
```

Every connection between gates is a numbered **net** that carries one bit. `inputs` and `outputs` list the net numbers for each pin, starting with bit 0. Even a one-bit pin has a list.

Names combine the `top:` from the design with the pin, such as `Select.a`. The `name:` you pass is only a label for the netlist.

> [!NOTE]
> The keys of `inputs` and `outputs` are strings in a new netlist, but symbols in one loaded with `IR.from_json`. That is why the example uses `:'Select.y'` at the end.

You can also pass a list of Ruby objects that are already connected to each other. Give each a different name, and set a connected input through the component that drives it.

A saved netlist can go straight to the gate simulator. If you also want to run the design on [another engine](./simulation.md), save the design's bytecode as well.

<a id="gate-operands"></a>

## Gates

Each entry in `gates` has a `type`, a list of input nets, one `output` net and, for a constant, a `value`.

| Type | Inputs, in order | Output |
| --- | --- | --- |
| `:and` | `a, b` | 1 if both are 1 |
| `:or` | `a, b` | 1 if at least one is 1 |
| `:xor` | `a, b` | 1 if they differ |
| `:not` | `a` | The opposite of `a` |
| `:buf` | `a` | The same as `a` |
| `:const` | None | `value` |
| `:mux` | `low, high, select` | `low` if `select` is 0, `high` if it's 1 |

> [!WARNING]
> The inputs of a `:mux` gate are in a different order from `mux(select, high, low)` in Ruby.

Larger operations are built from several gates. Selecting or joining bits needs no gates at all, because it only changes which nets are used.

<a id="synthesis-passes-and-ordering"></a>

## How a design becomes gates

The conversion runs LLVM CIRCT's `circt-opt`, and depends on the kind of logic:

- Simple AND, OR, XOR and selection logic can stay as it is.
- Arithmetic and comparisons are split into bits. Parts that are needed twice are shared.
- Latches, and arrays that are updated in place, are handled separately, because the usual steps don't allow logic that feeds back into itself.

If an operation isn't supported, the error names it. The code is in [`synthesis.rb`](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/synthesis.rb) and [`bit_vectors.rb`](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/bit_vectors.rb).

`schedule` lists the positions of the gates in the order in which to calculate them, so that every gate comes after the ones it depends on.

> [!WARNING]
> If gates form a loop, no such order exists. The [sorting step](https://github.com/circtio/circt-rb/blob/main/gems/circt-synth/lib/rhdl/codegen/netlist/toposort.rb) then keeps the original order and reports no error. A complete schedule is therefore no proof that there is no loop.

To find out where a value comes from, look for the gate with that `output` net, then do the same for its inputs, until you reach an input, a constant or a flip-flop.

<a id="storage-and-clock-edges"></a>

## Flip-flops, latches and memory

| Field | What it contains |
| --- | --- |
| `dffs` | One entry for each stored bit. On a rising edge of `clock`, `q` takes the value of `d`, if `en` is 1 or absent. |
| `rst`, `async_reset`, `reset_value` | The reset of a flip-flop. It has priority over writing. If `async_reset` is true, it doesn't wait for the clock. |
| `initial_value` | The value at the start of a simulation. Without it, `reset_value` is used. |
| `other_writes` | Further ways to write the same bit, each with its own `d`, `en` and `clock`. If several write at once, the last one wins. |
| `sr_latches` | Latches, which respond to `s` and `r` while `en` is 1. If both are 1, `r` wins. `qn` is the opposite of `q`. |
| `clock_inputs` | The input nets that the simulator treats as clocks |

A memory that can be written becomes flip-flops and selection logic, which can be very large. For a design with big memories, a [simulation without gates](../simulation/rtl-simulation.md) is usually faster. A ROM becomes constants and selection logic.

## Move the clock

The gate simulator can drive the clocks for you, or you can do it yourself.

**Automatic clocks.** `tick` raises all clocks and lowers them again. This is all you need for most designs. Use `evaluate` when you only want the logic to settle, without a clock.

**Your own clocks.** As soon as you `poke` a clock, the simulator stops driving any of them until you call `reset`. For each cycle, do the following in this order:

1. Set the clock to 0 and call `evaluate`.
2. Set the clock to 1 and call `tick`.

> [!WARNING]
> Don't call `evaluate` after setting the clock to 1. It records the new level, so the following `tick` no longer sees an edge and nothing is stored.

| Method | What it does |
| --- | --- |
| `evaluate` | Lets the logic settle and remembers the clock levels |
| `tick` | Runs one clock cycle, or with your own clocks applies the edge |
| `run_ticks(n)` | Calls `tick` `n` times without changing the inputs. With your own clocks, there is at most one edge. |
| `reset` | Sets inputs to 0, restores the starting values and returns to automatic clocks. This isn't the same as using the circuit's reset pin. Set your inputs again and call `evaluate` afterwards. |

<a id="bus-values-and-lane-masks"></a>

## How values are packed

The gate simulator runs many independent copies of the circuit at the same time. Each copy is called a **lane**, and has its own inputs and its own stored values. Because of this, values are arranged differently from the other simulators.

| Call | Meaning |
| --- | --- |
| `poke(name, [value, value, …])` | One value for each lane. Use this for anything wider than one bit. Lanes you leave out get 0. |
| `poke(name, number)` | One *bit* for each lane, starting with lane 0. Use this for one-bit pins. |
| `peek(name)` for a one-bit output | A number with one bit for each lane |
| `peek(name)` for a wider output | A list with one number for each *bit of the output*. Each number holds that bit for every lane. |

> [!WARNING]
> To set an eight-bit input to 5 in a single lane, write `[5]`. A plain `5` means something else: lanes 0 and 2 get all ones, and the others get zero.

For more than 64 lanes, always use a list. Values are limited to 64 bits.

### Example: four registers at once

This program runs four copies of an eight-bit register, with a different byte in each. The enable is off for lane 1, so that copy stays at zero. It then compares each lane with a register in Ruby. The last part drives the clock by hand, in lane 3 only.

[Build the gate interpreter](../installation/dev-environment.md#build-the-native-simulation-engines), save this as `register.rb` and run `bundle exec ruby register.rb`.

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

It prints what `peek` returned after the first write:

```text
[8, 13, 12, 8, 8, 8, 8, 8]
```

The four registers hold 2, 0, 6 and 255. To see how these numbers contain them, write each one in binary, with lane 3 on the left:

| Bit of the register | Number | Lane 3 (255) | Lane 2 (6) | Lane 1 (0) | Lane 0 (2) |
| --- | --- | --- | --- | --- | --- |
| 0 | 8 | 1 | 0 | 0 | 0 |
| 1 | 13 | 1 | 1 | 0 | 1 |
| 2 | 12 | 1 | 1 | 0 | 0 |
| 3 to 7 | 8 | 1 | 0 | 0 | 0 |

After the clock rises in lane 3 alone, only that lane stores the new zero. The registers then hold 2, 0, 6 and 0. The three further ticks change nothing, because the clock stays high.

<a id="runtime-selection-and-inspection"></a>

## Choose a gate engine

`CIRCT::Sim.gate_level(design, backend: :interpreter, lanes: 64)` converts the design and starts a simulator in one step. If you already have a netlist, pass it, or its JSON text, to [`CIRCT::Sim::Native::Netlist::Simulator.new`](https://github.com/circtio/circt-rb/blob/main/gems/circt-sim-gates/lib/rhdl/sim/native/netlist/simulator.rb). That is also the only way to use `:auto`.

| `backend:` | What it does | Most lanes |
| --- | --- | --- |
| `:interpreter` (default) | Starts immediately | 64 |
| `:jit` | Creates machine code in memory | 64 |
| `:compiler` | Compiles a native library. Slowest to start. | 512, depending on the processor |
| `:auto` | Uses the first one that is installed: compiler, JIT, then interpreter | |

The compiler can process more lanes at once with wider processor instructions. By default it chooses for you, or you can pass `simd:`.

| `simd:` | Lanes |
| --- | --- |
| `:scalar` | Up to 64 |
| `:avx2` | Up to 256 |
| `:avx512` | Up to 512 |

After creating a simulator, `backend` and `simd_mode` say what was chosen, `input_names` and `output_names` list the pins and `stats` gives the number of lanes, gates, flip-flops and nets. Call `close` when you have finished.

`LoadError` means that the engine isn't [built or installed](../installation/dev-environment.md#build-the-native-simulation-engines). For a slow version in pure Ruby, use `CIRCT::Sim::Native::Netlist::RubySimulator.new(ir, lanes: 4)`.

<a id="batch-coverage-and-verification"></a>

## Gate counts for the library

`bundle exec circt gates --stats` counts the gates in 53 components: most of the [component library](./components.md), plus the decoder and processor of CPU8. The other options are in the [command-line reference](./cli.md#count-or-save-gates).

A gate count is only a rough guide. It changes with the width, the compiler version and its settings, and doesn't tell you how large or fast a real chip would be. For that, [place and route the design](../synthesis/fpga-workflows.md).

<a id="runtime-sources"></a>

## Find a difference

If the gate simulator disagrees with another engine:

1. Use one lane, with the same starting values and the same clock levels.
2. Compare the outputs after every step until you find the first difference.
3. If it appears only after a clock edge, check `clock_inputs` first. If it appears without one, check the gates.
4. Set `RHDL_DUMP_NETLIST=1` to save the netlist to `tmp/netlists/`, and compare the pins, gates, flip-flops and schedule.

To run the project's own checks, use these commands in the workspace.

```sh
bundle exec rspec spec/rhdl/codegen/netlist_design_spec.rb
bundle exec rspec spec/rhdl/codegen/gate_level_equivalence_spec.rb
```

The tests for [stored values](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/netlist/state_parity_spec.rb) and [clocks](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/netlist/clock_parity_spec.rb) show the exact expected behavior.

The [interpreter](https://github.com/circtio/circt-runtime/blob/main/netlist/netlist_interpreter/src/lib.rs), [JIT](https://github.com/circtio/circt-runtime/blob/main/netlist/netlist_jit/src/lib.rs) and [compiler](https://github.com/circtio/circt-runtime/blob/main/netlist/netlist_compiler/src/lib.rs) calculate gates in their own way, but [share the code](https://github.com/circtio/circt-runtime/blob/main/netlist/common/mod.rs) for clocks, stored values and lanes. If all three give the same wrong answer after a clock edge, the problem is probably there or in the netlist.
