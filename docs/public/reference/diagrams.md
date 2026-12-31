---
title: "Diagram and schematic formats"
tags:
  - reference
  - diagrams
  - ruby
---

You can draw a circuit from the command line, from Ruby or as data for the interactive viewer. This page lists the options and file formats for each. For an introduction, see [Diagrams](../tools/diagrams.md).

<a id="diagram-levels"></a>

## Choose what to draw

There are four kinds of diagram. Each is available both as a `--level` on the command line and as a method in Ruby.

| `--level` | Method of `CIRCT::Diagram` | What it shows |
| --- | --- | --- |
| `component` | `component(instance)` | One box with all its pins |
| `hierarchy` | `hierarchy(instance, depth: 1)` | The components inside this one and how they are connected. Increase `depth:` to look further inside, or pass `:all`. |
| `netlist` | `netlist(instance)` | Every component at every depth, with its connections |
| `gate` | `gate_level(ir, bit_blasted: false, collapse_buses: true)` | Individual gates and flip-flops. It needs a netlist from [gate synthesis](../synthesis/gate-synthesis.md). |

The first three show only components and the wires between them. Logic that you write in a `behavior` block doesn't appear, so a component made of nothing else is a single box. To see its operations, use `gate` or an [interactive schematic](#schematic-format).

<a id="cli-output-and-paths"></a>

## Draw from the command line

Run these commands in the [workspace](../installation/dev-environment.md). `bundle exec circt tui --list` shows the [names](./cli.md#component-names) you can use.

```sh
bundle exec circt diagram arithmetic/full_adder --out build/views
bundle exec circt diagram arithmetic/full_adder --level netlist --format dot --out build/views
bundle exec circt diagram sequential/register_8bit --level gate --format dot --out build/views
bundle exec circt diagram sequential/register_8bit --level gate --bit-blasted --format png --out build/bits
```

| Option | What it does | Default |
| --- | --- | --- |
| `--level` | Chooses the [kind of diagram](#choose-what-to-draw) | `component` |
| `--format` | `svg`, `png` or `dot`. The first two need [Graphviz](#install-graphviz). | `svg` |
| `--out DIR` | Chooses the output directory | `diagrams` |
| `--depth N` | Limits how far inside a `hierarchy` goes. `all` shows everything. | `1` |
| `--bit-blasted` | Draws each bit of a port separately in a `gate` diagram. Otherwise a bus is one box, with labels such as `q[3]` on its lines. | Off |

The file is named after the instance and the level, so the two register commands write `build/views/reg8_gate.dot` and `build/bits/reg8_gate.png`. A second drawing with the same level and format replaces the first, so use another directory if you want to keep both.

### Draw the whole library

`bundle exec circt diagram --all` draws every library component into `diagrams/`. To draw only one kind, add `--mode`. The options `--out`, `--format` and `--level` have no effect here.

| `--mode` | Files in `diagrams/` |
| --- | --- |
| `component` | `component/<category>/<name>.txt`, `.svg` and `.dot` |
| `hierarchical` | `hierarchical/<category>/<name>.txt`, `.svg` and `.dot` |
| `gate` | `gate/<category>/<name>.txt` and `.dot`, for the components in the [gate list](./gate-level.md#gate-counts-for-the-library) |

It also writes an index, `diagrams/README.md`. Check the output for errors, because one component failing doesn't stop the rest.

> [!WARNING]
> `circt diagram --clean` deletes these three directories and the index completely. Don't keep your own files there.

<a id="ruby-graph-api"></a>

## Work with a diagram in Ruby

Each method of `CIRCT::Diagram` returns a graph made of nodes and edges. This example finds the gate that produces the carry of a full adder, then saves the graph in two formats. Follow the connections by ID and not by label, because several gates can have the same label.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/diagram'
require 'circt/synth'

adder = CIRCT::HDL::FullAdder.new('adder')
instances = CIRCT::Diagram.netlist(adder)
p instances.nodes.values.map(&:label)

design = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
netlist = CIRCT::Synth::Lower.from_components(design)
graph = CIRCT::Diagram.gate_level(netlist)
carry = graph.nodes.values.find { |n| n.kind == :port && n.label.end_with?('.cout') }
edge = graph.edges.find { |e| e.to == carry.id }
driver = graph.nodes.fetch(edge.from)
raise 'missing carry gate' unless driver.kind == :gate
p [driver.label, carry.label]

File.write('adder-gates.dot', graph.to_dot)
File.write('adder-graph.json', graph.to_json)
```

```text
["FullAdder\nadder"]
["OR", "Add.cout"]
```

| Field | What it contains |
| --- | --- |
| `name` | The name of the graph |
| `nodes` | The boxes, each with an `id`, `kind`, `label` and `metadata`. In Ruby this is a hash by ID, and in JSON it's a list. |
| `edges` | The lines, each with the IDs of its two ends in `from` and `to`, and sometimes a `label` |
| `clusters` | Groups of nodes that are drawn together |

In a gate diagram, a wire labeled `n23` is number 23 in the [netlist](./gate-level.md). A flip-flop has lines for its data input and output, and for enable and reset if it has them. The drawing leaves out some details, such as latches and starting values. Look in the netlist for those.

<a id="graphviz-and-file-formats"></a>

## Install Graphviz

The command line uses [Graphviz](https://graphviz.org) to produce SVG and PNG files.

| System | How to install it |
| --- | --- |
| macOS | `brew install graphviz` |
| Debian or Ubuntu | `sudo apt install graphviz` |
| Windows | Use the installer from graphviz.org and add its `bin` directory to `PATH` |

Check that `dot -V` works. You can also run `dot` yourself on a saved `.dot` file, which lets you change the style and shows any errors.

```sh
dot -V
dot -Tsvg -Gbgcolor=transparent -Nfontname=Helvetica adder-gates.dot -o adder-gates.svg
dot -Tpng -Gdpi=144 adder-gates.dot -o adder-gates.png
```

> [!NOTE]
> If Graphviz is missing or fails, the command prints a warning and saves a `.dot` file, even though its last line may still name an `.svg`. Check which file you got.

From Ruby, `CIRCT::Diagram::RenderSVG.render(graph, format: 'svg')` returns the image, or `nil` if Graphviz failed. For `format: 'png'`, save the result with `File.binwrite`.

### Draw one component without Graphviz

After `require 'circt/diagram'`, every component object has these methods. They draw a single box or a list, and don't need Graphviz.

| Method | What it returns |
| --- | --- |
| `to_diagram` | The component as a box in text |
| `to_schematic` | The same with more detail |
| `to_hierarchy(max_depth: 3)` | An indented list of the components inside |
| `to_dot`, `to_svg` | A drawing as DOT or SVG. `save_dot(path)` and `save_svg(path)` write it to a file. |

The text methods accept `show_values: true` to include current values, `show_widths: false` to hide widths and `style: :ascii` for terminals without line characters. `print_diagram`, `print_schematic` and `print_hierarchy` print the text for you.

<a id="interactive-schematic-format"></a>

## Schematic format

The [interactive viewer](../tools/diagrams.md) uses a different format, which also records how each line in the drawing relates to a signal in the simulator. `CIRCT::Codegen::Schematic.bundle` creates it from a compiled design.

The result contains `top_path` and a list of `components`. Each component has a `path`, the paths of its `children`, a `parent_path` and its own `schematic`. This example finds the pins connected to the carry output of a full adder.

<!-- test:compiled -->
```ruby
require 'circt/components'
require 'circt/diagram'

design = CIRCT.compile(CIRCT::HDL::FullAdder, frontend: :ruby, top: 'Add')
bundle = CIRCT::Codegen::Schematic.bundle(design: design)
top = bundle.fetch(:components).find { |c| c[:path] == bundle.fetch(:top_path) }
drawing = top.fetch(:schematic)
carry = drawing.fetch(:nets).find { |net| net[:name] == 'cout' }
pins = drawing.fetch(:pins).to_h { |pin| [pin.fetch(:id), pin] }
p carry.fetch(:live_name)
p carry.fetch(:endpoint_pin_ids).map { |id| pins.fetch(id).fetch(:symbol_id) }
```

```text
"cout"
["sym:top:io:cout", "sym:top:op:assign:2", "sym:top:self"]
```

| Part of a schematic | What it describes |
| --- | --- |
| `symbols` | The boxes: components, operations and external pins |
| `pins` | Where lines can attach. Each has the `symbol_id` of its box, a side, a direction and a width. |
| `nets` | The signals. Each lists the pins that it connects. |
| `wires` | The lines, each with a `net_id`, a `from_pin_id` and a `to_pin_id`. One signal can have several. |
| `live_name` | The signal's name in the simulator, so that the viewer can show its value. Always use it with a [model from the same build](../architecture/artifacts.md). If it's missing, no value is available for that signal. |

<a id="troubleshooting-the-drawing"></a>

## Fix problems with a diagram

| Problem | What to check |
| --- | --- |
| The hierarchy shows pins but nothing inside | The component may contain only a `behavior` block, which this kind of diagram doesn't show. Use `gate` or a schematic. Otherwise, increase `--depth`. |
| A connection is missing | Make sure that both ends are included at this depth, and that something really drives the wire. |
| A gate is missing | The compiler may have merged it with another, or it may be a latch, which isn't drawn. Look at `gates`, `dffs` and `sr_latches` in the [netlist](./gate-level.md#create-and-save-a-netlist). |
| Drawing takes very long | Find the part you need with `--level hierarchy --depth 1` and draw only that. Leave out `--bit-blasted`. |
| The file is empty or opens as text | Run `dot -Tsvg` on the saved `.dot` file and read the error. If the SVG opens correctly on its own, the problem is in the page that contains it. |

The source code for all of this is in the [diagram](https://github.com/circtio/circt-rb/blob/main/gems/circt-diagram/lib/rhdl/diagram.rb) and [schematic](https://github.com/circtio/circt-rb/blob/main/gems/circt-diagram/lib/rhdl/codegen/schematic/schematic.rb) modules.
