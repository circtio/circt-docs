---
title: "OpenSPARC T1: an eight-core processor"
tags:
  - showcase
  - import
  - sparc64
---

OpenSPARC T1 is a server processor that Sun published as open-source Verilog. This [project](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/README.md) imports the complete chip, version 1.7, into Ruby. It has eight cores with four hardware threads each, a shared floating-point unit, and four banks of cache connected by a crossbar switch.

The guide starts with one of the chip's smallest parts, which you can change and test in seconds, and works up to comparing the whole chip with the original. For a smaller system with two cores, see [SPARC64](./sparc64.md).

## Watch all 32 strands

[Run the chip8 barrier](https://circt.io/simulator/?runner=sparc_t1&demo=barrier&speed=max).
The worker starts from cold reset. The display counts pad events before
the first monitored clock. A full run can take several minutes.

For a quick look, [open T1 paused](https://circt.io/simulator/?runner=sparc_t1)
and choose **Recorded run**. Move the slider to follow a separate native
recording of Sun’s false-sharing diagnostic. Choose **Live chip** to return
to the worker at the same clock you left it.

Each column of the grid represents a core. All four strands on every core
must arrive before any can leave. Each strand then stores its own word
four times. After all 32 good traps the live worker advances another
128 clocks, then checks the barrier byte and 32 four-byte words in the
L2 arrays. The run finishes at monitored clock 27,168.

Open **Hierarchy** during a live run to see a chart for each core. The
chart shows changes sampled over the last six seconds of running time.
The count below the core name shows how many of its four strands have
reached the latest milestone. After the last trap, each core still reads
**4/4 passed** as the board finishes the outstanding writes and checks L2.

<a id="select-a-data-input"></a>

## Change a small part

This multiplexer chooses one of four inputs. The program uses the imported class at a width of seven bits. Save it as `select.rb` in the [workspace](../installation/dev-environment.md) and run `bundle exec ruby select.rb`.

<!-- test:compiled -->
```ruby
require 'circt/dsl'
root = ENV.fetch('CIRCT_WORKSPACE', Dir.pwd)
require File.join(root, 'examples/sparc_t1/raised/common/rtl/mux4ds')

mux = Mux4ds.new('select', SIZE: 7)
[0x41, 2, 3, 0x23].each_with_index { |value, i| mux.set_input(:"in#{i}", value) }
values = [0, 3].map do |which|
  4.times { |i| mux.set_input(:"sel#{i}", i == which ? 1 : 0) }
  mux.propagate
  mux.get_output(:dout)
end
raise 'wrong selection' unless values == [0x41, 0x23]
puts "input 0: #{values[0]}, input 3: #{values[1]}"
```

```text
input 0: 65, input 3: 35
```

The multiplexer has four select signals, and exactly one of them should be 1. Setting `sel0` chooses the first input and `sel3` the last.

To change it, make a copy so that the original stays intact:

1. Copy [`mux4ds.rb`](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/common/rtl/mux4ds.rb) next to `select.rb`.
2. In `select.rb`, replace the `require File.join(...)` line with `require_relative 'mux4ds'`.
3. In your copy of the multiplexer, replace `1 => in0` with `1 => in3`. The key 1 is the value of the four select signals when only `sel0` is set.
4. Change the expected values in `select.rb` to `[0x23, 0x23]` and run it again. Both selections now give 35.

## Which parts can change size

The importer keeps a part's width adjustable when it can. When you use one of these parts yourself, always pass `SIZE:`, because the default is whatever width this chip happened to need.

| Kind of class | Number, out of 1,369 |
| --- | --- |
| Adjustable size | 474, made from 26 original modules |
| Has parameters, but fixed at the imported size | 83 |
| Never had parameters | 812 |

The comment at the top of each class says where it came from. For the fixed ones, `fixed_reason` in the [import report](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/import_report.json) explains what prevented the size from being adjustable.

Two checks cover the adjustable parts:

- A [test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/sparc_t1/reusable_cells_spec.rb) rebuilds a [flip-flop](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/jbi/jbi_mout/rtl/dffsle_ns.rb) at three widths and compares each with Sun's original.
- A [separate checker](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/tools/verify-wrappers) tries all 332,216 combinations of inputs and stored values for nine parts at the sizes used in the chip.

## Two details that are easy to break

Both of these depend on exactly what happens at a clock edge. If you change the parts involved, test them together with whatever uses their output.

<a id="follow-a-register-window-save"></a>

### Saving registers during a write

SPARC gives each procedure its own set of registers, called a window. When a procedure starts, the processor saves the current window. If another instruction writes one of those registers on the same clock edge, the saved copy has to contain the **new** value. A version that saved the old one would still pass a simple test of reading and writing. The [processor checks](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/docs/processor.md) cover this case.

<a id="follow-a-load-across-clock-domains"></a>

### Passing data between two clocks

The cores and the I/O bridge run on different clocks, so requests wait in a [small memory](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/srams/rtl/bw_rf_16x65.rb) between them. A [register](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/iobdg/c2i/rtl/c2i_sdp.rb) reads each request on the same clock edge that turns the memory's output off. It has to capture the value from just before the edge, because afterwards the output is all ones. A test that looked only at the memory after the edge would miss the problem.

<a id="compare-whole-systems"></a>

## Compare the whole chip with the original

First download the original source with `git submodule update --init examples/sparc_t1/reference` and set up the [Verilog importer](../reference/import.md#verilog-and-systemverilog). These two commands repeat the import and check every file, then export the Ruby version as Verilog.

```sh
bundle exec circt examples sparc-t1 verify
bundle exec circt examples sparc-t1 export --out build/t1-export
```

To run Sun's own test programs on both versions, also install the [diagnostic tools](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/docs/diagnostics.md#linux-setup) and [Verilator 5.048](../installation/dev-environment.md#install-verilator-5048). Use a new output directory for each build.

```sh
bundle exec circt examples sparc-t1 compare --out build/t1-check --jobs 2
```

This runs two programs. You can use the same build for three more.

```sh
bundle exec circt examples sparc-t1 replay --build build/t1-check/build --out build/t1-fp \
  --diagnostic fitod_rnd_near:chip8_full --diagnostic fitos_rnd_near:chip8_full
bundle exec circt examples sparc-t1 replay --build build/t1-check/build --out build/t1-tlb \
  --diagnostic red_tlb:chip8_mini
```

| Program | What it tests |
| --- | --- |
| `red_pcr_pic:chip8_mini` | Performance counters, on one thread |
| `tso_fs8cvs:chip8` | All 32 threads writing to neighboring addresses in memory |
| `fitod_rnd_near:chip8_full` | Converting seven integers to double precision |
| `fitos_rnd_near:chip8_full` | Converting 45 integers to single precision |
| `red_tlb:chip8_mini` | All 64 entries of both address translation tables. This one takes longer. |

The double-precision program checks only the lower half of its intermediate results, so it is a weaker test than the others. The [diagnostic notes](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/docs/diagnostics.md#floating-point-conversions) explain why.

### If the two versions differ

Each run directory contains `retire.tsv`, which has one line for every completed instruction, with its clock cycle, thread and address. Compare the files from the two versions and look for the first line that differs. To find the thread number, multiply the core number by four and add the thread's number within that core.

`dram.tsv` lists the memory requests. The first one should fetch the reset instruction at `0x40020`.

### Recorded results

In these runs, both versions produced the same instructions in the same order. They used Verilator 5.032.

| Program | Clock cycles | Matching register writes | Also matched |
| --- | --- | --- | --- |
| `red_pcr_pic` | 12,652 | 51 | |
| `tso_fs8cvs` | 27,168 | 21,053 | 129 bytes in the cache |
| `red_tlb` | 250,974 | 1,572 | 1,705 memory reads |

These results show that the two versions agree on these programs. They don't cover every instruction, writes to external memory or the electrical timing of the real chip.

**Reference** · [Importing HDL as Ruby](../reference/import.md) · [Command-line reference](../reference/cli.md)
