---
title: "Verilog export"
tags:
  - synthesis
  - verilog
  - ruby
---

The compiler emits a Verilog hierarchy from a Ruby class, an initialized instance or a verified design. Use a stable top name, check the port widths and run the same vectors on the original and exported modules.

## Export a counter with the CLI

From the [configured workspace](../installation/dev-environment.md), choose a fresh output directory and override the top name. Choose `--lang verilog` for RTL or [export FIRRTL](../reference/export.md#firrtl-export) to inspect the input to lowering.

```sh
bundle exec circt export --lang verilog --top Acc --out build/counter CIRCT::HDL::Counter
```

Inspect `build/counter/Acc.v`. Look for `module Acc`, the eight-bit `d` and `q` pins, and the sensitivity list containing both `posedge clk` and `posedge rst`. The library counter has an asynchronous reset. The [register tutorial](../installation/first-circuit.md) requests synchronous reset and should have only the clock edge in its event control.

## Export from Ruby

Run this program with `bundle exec ruby export.rb`. It creates `build/half/Half.v`, then reimports it to check that the pin contract survived. The Verilog importer needs `circt-verilog` on the tool path.

<!-- test:compiled -->
```ruby
require 'fileutils'
require 'circt/components'
require 'circt/core'

design = CIRCT.compile(CIRCT::HDL::HalfAdder, frontend: :ruby, top: 'Half')
FileUtils.mkdir_p('build/half')
path = 'build/half/Half.v'
File.write(path, CIRCT::Codegen.verilog(design))

copy = CIRCT.compile(path, frontend: :verilog, top: 'Half')
interface = ->(d) { d.interface.map { |p| [p.name, p.direction, p.width] }.sort }
raise 'port mismatch' unless interface.call(copy) == interface.call(design)
puts File.read(path)
```

The test checks shape. Use all four pairs of input bits to verify the truth table. The [import guide](./legacy-ip-integration.md) demonstrates that second check.

## Export APIs

| Method | Use |
| --- | --- |
| `CIRCT::Codegen.verilog(design)` | Export the exact design already inspected or tested |
| `ComponentClass.to_verilog(top_name: 'Top')` | Export directly from a component class |
| `ComponentClass.to_verilog_hierarchy(top_name: 'Top')` | Request the class hierarchy explicitly |
| `ComponentClass.to_mlir_hierarchy(top_name: 'Top')` | Inspect the intermediate hardware unit |
| `ComponentClass.to_firrtl_hierarchy(top_name: 'Top')` | Inspect the FIRRTL input for the complete Ruby hierarchy |

`circt export --all --scope lib` selects the component library. Other batch scopes are `examples` and `all`. For Verilog only, use `--tool` and repeated `--tool-arg` settings for the external exporter. Record those options beside the top, workspace revision and compiler version. For a physical board continue to [constraints and timing](./fpga-workflows.md).

## Export a synchronous register

Suppose an external module needs a 16-bit register with an enable input. The receiving design cares about more than the bus width. It also depends on the clock edge, the reset polarity and whether assertion takes effect between edges.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Ruby generator</span><small>16-bit input and output</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Verified design</span><small>Named Store16</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>HDL file</span><small>Store16.v</small></div>
  </div>
</figure>

An explicit reset kind makes the timing contract visible in the Ruby source. The check confirms both data ports are sixteen bits wide before writing the output file.

Set up the [compiler environment](../installation/dev-environment.md). Save `store16.rb` at the workspace root and run `bundle exec ruby store16.rb`.

<!-- test:compiled -->
```ruby
require 'circt/dsl'
require 'circt/core'

class Store16 < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential
  input :clk
  input :rst
  input :en
  input :d, width: 16
  output :q, width: 16

  sequential clock: :clk, reset: :rst, reset_kind: :sync,
             reset_values: { q: 0 } do
    q <= mux(en, d, q)
  end
end

design = CIRCT.compile(Store16, frontend: :ruby, top: 'Store16')
widths = design.interface.to_h { |pin| [pin.name, pin.width] }
raise 'wrong interface' unless widths.values_at('d', 'q') == [16, 16]
File.write('Store16.v', CIRCT::Codegen.verilog(design))
```

Inspect `Store16.v` for the rising clock edge. A high reset selects zero on that edge. The input enable controls updates when reset is low. Keep this file with the test expectations and workspace revision.

### Use a short handoff test

| Reset | Enable | Input | Output after rising edge |
| --- | --- | --- | --- |
| 1 | 1 | 0xFFFF | 0x0000 |
| 0 | 1 | 0xA5A5 | 0xA5A5 |
| 0 | 0 | 0xFFFF | 0xA5A5 |
| 0 | 1 | 0x0001 | 0x0001 |

Run the same vectors through [a native session](../simulation/rtl-simulation.md) and the receiving environment. For a board build, add [pin and timing constraints](fpga-workflows.md).

**Reference** · [HDL export](../reference/export.md)
