---
title: "Export Verilog"
tags:
  - synthesis
  - verilog
  - ruby
---

Export a component as Verilog when you want to use it in another hardware project or load it onto an FPGA. You can export from the command line, or from Ruby if you also want to check the result.

You need the compiler, so [set up the development environment](../installation/dev-environment.md) first. Run each example from the workspace root.

<a id="export-a-counter-with-the-cli"></a>

## Export from the command line

This command exports the library counter, names the module `Acc` and writes it to `build/counter`. Use a new output directory so that you don't mix it with older files.

```sh
bundle exec circt export --lang verilog --top Acc --out build/counter CIRCT::HDL::Counter
```

Open `build/counter/Acc.v` and look for `module Acc` with the eight-bit pins `d` and `q`. The clocked block reacts to both `posedge clk` and `posedge rst`, because this counter's reset doesn't wait for the clock. A register with a synchronous reset, such as the one in the [first tutorial](../installation/first-circuit.md), lists only the clock.

To see the format the compiler works from, export [FIRRTL](../reference/export.md#export-firrtl) instead.

<a id="export-from-ruby"></a>

## Export from Ruby and check the pins

This program writes `build/half/Half.v`, imports it again and checks that the pins kept their names, directions and widths. Save it as `export_half.rb` and run `bundle exec ruby export_half.rb`.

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
puts File.read(path).strip
```

```text
module Half(
 input a,
 input b,
 output sum,
 output cout
);

 assign sum = a ^ b;
 assign cout = a & b;
endmodule
```

Matching pins don't prove that the logic is right. The [import guide](./legacy-ip-integration.md) shows how to test the behavior as well.

<a id="export-a-synchronous-register"></a>

## Export a register for another project

Whoever uses your module needs to know more than its pin names. They also need to know which clock edge it uses, whether its reset is active high or low, and whether reset waits for the clock. State these choices in the Ruby source instead of relying on defaults, as this 16-bit register does.

<figure class="circuit-figure">
  <div class="drawing flow">
    <div class="node"><span>Ruby generator</span><small>16-bit input and output</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>Verified design</span><small>Named Store16</small></div>
    <span aria-hidden="true">→</span>
    <div class="node"><span>HDL file</span><small>Store16.v</small></div>
  </div>
</figure>

Save it as `store16.rb` and run `bundle exec ruby store16.rb`.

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
puts 'Wrote Store16.v'
```

```text
Wrote Store16.v
```

<a id="use-a-short-handoff-test"></a>

Send a few test cases along with the file, so that the other project can check the module in its own tools. These four cover reset, a write, a hold and a second write.

| Reset | Enable | Input | Output after the rising edge |
| --- | --- | --- | --- |
| 1 | 1 | `0xFFFF` | `0x0000` |
| 0 | 1 | `0xA5A5` | `0xA5A5` |
| 0 | 0 | `0xFFFF` | `0xA5A5` |
| 0 | 1 | `0x0001` | `0x0001` |

Run the same cases through a [compiled simulation](../simulation/rtl-simulation.md) before you hand over the file. If it's going onto a board, continue with [Run a design on an FPGA](./fpga-workflows.md).

<a id="export-apis"></a>

## Export methods

| Method | Use it to |
| --- | --- |
| `CIRCT::Codegen.verilog(design)` | Export the exact design you have already tested |
| `ComponentClass.to_verilog(top_name: 'Top')` | Export straight from a component class |
| `ComponentClass.to_verilog_hierarchy(top_name: 'Top')` | The same, stating that the components inside it are included |
| `ComponentClass.to_mlir_hierarchy(top_name: 'Top')` | See the compiler's hardware format |
| `ComponentClass.to_firrtl_hierarchy(top_name: 'Top')` | See the FIRRTL input for the whole design |

To export many components at once, use `circt export --all` with `--scope lib`, `--scope examples` or `--scope all`. You can pass options to the external Verilog exporter with `--tool` and `--tool-arg`. If you do, record them together with the module name, workspace revision and compiler version, so that someone else can reproduce the file.

**Reference** · [Import and export formats](../reference/export.md)
