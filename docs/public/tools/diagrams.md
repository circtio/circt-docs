---
title: "Diagrams and visualizer"
tags:
  - tools
  - diagrams
---

A component diagram shows the ports of a module. A hierarchy identifies the instance that owns a signal. A netlist shows connections between instances. A gate diagram expands the logic into primitive operations.

## Generate SVG and DOT diagrams

Use [the CLI](./cli.md) from a configured workspace. The command prints each output path. For Graphviz-backed formats install the `dot` executable.

```sh
bundle exec circt diagram CIRCT::HDL::FullAdder --level component --format svg --out build/views
bundle exec circt diagram CIRCT::HDL::FullAdder --level gate --bit-blasted --format dot --out build/views
```

Available single-component levels are `component`, `hierarchy`, `netlist` and `gate`. Use `--depth 2` or `--depth all` for nested components. `--bit-blasted` separates individual gate-level wires. Choose SVG for a scalable illustration, DOT for further graph processing or PNG for a raster image. The batch spelling differs slightly. `--all --mode hierarchical` requests the hierarchy for each component.

## Generate a schematic bundle in Ruby

Save this as `draw.rb` and run `bundle exec ruby draw.rb`. The object methods generate local views. The schematic bundle supplies hierarchy and signal metadata to an interactive viewer.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/diagram'

adder = CIRCT::HDL::FullAdder.new('adder')
File.write('adder.svg', adder.to_svg)
File.write('adder.dot', adder.to_dot)
puts adder.to_diagram

design = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
schematic = CIRCT::Codegen::Schematic.bundle(design: design)
p schematic.fetch(:top_path)
raise 'empty hierarchy' if schematic.fetch(:components).empty?
```

`CIRCT::Diagram.component`, `hierarchy` and `netlist` build graph views from instances. `CIRCT::Diagram.gate_level` takes a [lowered gate netlist](../synthesis/gate-synthesis.md). A class's `to_schematic` produces structured data. Use the instance methods for quick inspection and file output.

## Compare carry generation and propagation

Select `cout` under **Probe** in the full adder. Set `a = b = 1` and toggle `cin`. The operands generate a carry, so `cout` stays high in **Waveforms**. Clear `b` and toggle `cin` again. Now `cout` follows `cin`. Compare the measured values in **Trace**.

<div data-lab="adder"></div>

The waveform viewer groups consecutive equal bus values. Use **Mark** to compare two samples and **Ruby** to inspect the implementation. A missing sample indicates an unknown value.

## Simulator schematic

The [full simulator](../simulation/browser-simulation.md) uses a schematic model with layout, viewport navigation, hit testing and live values. Canvas 2D and WebGL 2 share the drawing primitives. A drawing worker can update activity without rebuilding the hardware model. Match the schematic's `live_name` to the [source map](../architecture/artifacts.md) before looking up a nested signal.

Use a [circuit embed](./embedding.md) to include waveforms, traces and tests in a design review.

## Trace a carry through two graph formats

The carry in a full adder can come from two operands that are both one, or from an incoming carry that passes through unequal operands. Probe carry-out, then compare the routes at inputs 110 and 101.

The order of the three digits is `a`, `b` and `cin`. Both combinations produce the same sum and carry. Their intermediate signals explain the difference.

<div data-lab="adder"></div>

A diagram in a code review should be reproducible. Generate the source graph and the rendered image from one named instance.

Set up the [compiler environment](../installation/dev-environment.md). Save `views.rb` at the workspace root and run `bundle exec ruby views.rb`.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/diagram'

part = CIRCT::HDL::FullAdder.new('add')
graph = part.to_dot
drawing = part.to_svg
raise 'missing graph' unless graph.include?('digraph')
raise 'missing SVG' unless drawing.include?('<svg')
File.write('add.dot', graph)
File.write('add.svg', drawing)
puts part.to_diagram
```

Open `add.svg` to check the pin names. `add.dot` is the graph description. For a gate-level drawing, use `bundle exec circt diagram CIRCT::HDL::FullAdder --level gate --format svg --out build/views`.

### Pick the smallest useful view

| Question | View |
| --- | --- |
| What can a caller connect? | Component boundary |
| Where is the ALU instantiated? | Hierarchy |
| Which wire reaches this input? | Netlist |
| Which operations generate a carry? | Gate path |
| When did that carry change? | Timing history or VCD |

The [browser simulator](../simulation/browser-simulation.md) connects live values to a schematic. To share an interactive view in your own article, use the [embed configurator](embedding.md).

**Reference** · [Diagram formats](../reference/diagrams.md)
