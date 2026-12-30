---
title: "From a multiplexer to the eight-core OpenSPARC T1"
tags:
  - showcase
  - import
  - sparc64
---

The [chip8 project](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/README.md) starts with Sun's OpenSPARC T1 version 1.7. It contains eight SPARC cores, four hardware threads per core, a shared FPU and a crossbar connected to four L2 banks. The [S1 and W1 project](./sparc64.md) covers the smaller Wishbone system.

## Select a data input

A four-way multiplexer is small enough to experiment with in the Ruby interpreter. Save this as `select.rb` and run `bundle exec ruby select.rb` from the [workspace](../installation/dev-environment.md). The example uses the generated class and changes its port width to seven bits.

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
p values
```

The four select inputs use one-hot encoding. Selecting `sel0` copies 65 to `dout`. Selecting `sel3` copies 35. In [the generated class](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/common/rtl/mux4ds.rb), the keys 1 and 8 correspond to the bits in the concatenated select vector. Copy `mux4ds.rb` next to `select.rb` and change the `require File.join(...)` line to `require_relative 'mux4ds'`. In your copy replace `1 => in0` with `1 => in3`. Update the expected pair in `select.rb` to `[0x23, 0x23]` and rerun it. Both selections now return 35.

The importer identified a width parameter on this cell. In the chip8 tree, 474 of 1,369 classes retain parameter logic from 26 definitions. Another 83 keep fixed parameter values. The remaining 812 come from definitions with no parameters. Look at the comment above each class for its source position and configuration. Set `SIZE:` when reusing a cell since the Ruby default is the width chosen in this chip. For each fixed parameter specialization the [import report](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/import_report.json) includes a `fixed_reason` with the first constraint and its source location.

The [settable flip-flop](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/jbi/jbi_mout/rtl/dffsle_ns.rb) goes one level deeper. It computes an enable and the next word, then passes its width to a register with `SIZE: :SIZE`. The [regression test](https://github.com/circtio/circt-workspace/blob/main/spec/examples/sparc_t1/reusable_cells_spec.rb) takes a three-bit instance, rebuilds it at three different widths and compares both phases of the clock against Sun's original logic.

For the widths used in the chip, the [wrapper checker](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/tools/verify-wrappers) compares the full export with Sun's original cells. It tries all 332,216 binary combinations of inputs and stored values across nine wrappers. A mismatch reports the wrapper, input row, clock phase and both sets of pin values.

## Follow a register-window save

A SPARC register window lets a procedure use its own local registers and share arguments with its caller. A save can coincide with a write to a register on the same clock edge. In Sun's integer register file the write uses a blocking assignment. A later read in the same process must see that value. Otherwise the saved window can contain the old word even when the individual read and write ports appear correct.

The [processor checks](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/docs/processor.md) run the original Verilog and newly compiled Ruby on the same inputs. They also follow four strands through a short branch loop, including its delay slots. These checks isolate individual subsystems before the complete chip runs.

## Follow a load across clock domains

Sun's false-sharing diagnostic first reads which cores are available. The instruction at `0x400f0` issues a load from `0x9800000830`. The crossbar carries the request to the I/O bridge. Two [65-bit SRAMs](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/srams/rtl/bw_rf_16x65.rb) hold the packet while the write pointer crosses to the slower bus clock.

Look at the [packet register](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/raised/iobdg/c2i/rtl/c2i_sdp.rb). It captures `cpu_buf_dout` when `cpu_buf_rd` is high. The same edge can disable the SRAM read port. That disabled port returns all ones, so the register must capture the previous word before the output changes. This is why the memory tests also check a downstream consumer. A test sampling the SRAM alone after the edge can miss a lost packet.

## Compare whole systems

Initialize `examples/sparc_t1/reference` and [set up the Verilog importer](../reference/import.md#verilog-and-systemverilog). The first command regenerates the tree and checks every file. The second command uses the checked-in Ruby as the sole hardware input.

```sh
bundle exec circt examples sparc-t1 verify
bundle exec circt examples sparc-t1 export --out build/t1-export
```

The generated top exposes eight writeback-valid bits, eight thread identifiers, 48-bit virtual PCs and 40-bit physical PCs. The monitor samples after the delayed local clock edge. It identifies a strand by multiplying the core number by four and adding the local thread number.

To replay Sun's diagnostics, install the [diagnostic toolchain](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/docs/diagnostics.md#linux-setup) and [Verilator 5.048](../installation/dev-environment.md#install-verilator-5048). Use a fresh output directory for each build.

```sh
bundle exec circt examples sparc-t1 compare --out build/t1-check --jobs 2
```

| Program | Required observations |
| --- | --- |
| `red_pcr_pic:chip8_mini` | Strand 0 visits the counter checks in order and retires the hypervisor good trap. |
| `tso_fs8cvs:chip8` | Each of 32 strands executes its own entry, performs four stores and reaches a good trap. The final barrier byte and 32 result words match the program. |

Sun's two integer conversion programs share the floating-point unit. Try both with the existing binaries. Pass `--diagnostic` once per target. The runner assembles each image, then runs it on the reference and the Ruby build.

```sh
bundle exec circt examples sparc-t1 replay --build build/t1-check/build --out build/t1-fp \
  --diagnostic fitod_rnd_near:chip8_full --diagnostic fitos_rnd_near:chip8_full
```

`FITOD` converts seven signed integers to double precision. `FITOS` converts 45 to single precision. Both programs check for unexpected results and exceptions. The harness checks the final conversion of −2,147,483,648 and the floating-point status register in L2. Sun's double-precision program branches on the low 32 bits of the difference, so intermediate results have more limited coverage. See the [diagnostic details](https://github.com/circtio/circt-workspace/blob/main/examples/sparc_t1/docs/diagnostics.md#floating-point-conversions).

To test translation lookaside buffers, keep the binaries and run
`bundle exec circt examples sparc-t1 replay --build build/t1-check/build --out build/t1-tlb --diagnostic red_tlb:chip8_mini`.
This longer test writes and reads all 64 entries of the instruction and data TLBs on strand 0. Sun's program checks that writing an invalid translation sets the used bit. Both builds reached the hypervisor good trap after 250,974 cycles. All 1,572 writeback events and 1,705 DRAM read requests matched.

The two models finished the counter test in 12,652 cycles with 51 matching writeback events. The false-sharing program finished in 27,168 cycles. All 32 strands passed, with 21,053 matching writeback events and 129 verified bytes in L2. These measurements used Verilator 5.032.

Compare the two `retire.tsv` files in each run directory. A line records the processor cycle, strand, virtual address and physical PC bits observed at writeback. Sun's monitor includes faults and retries in this stream. A bad trap, timeout, missing program step, unexpected DRAM request or differing trace fails the run.

In `dram.tsv`, the first memory request fetches the reset instruction at `0x40020`. The chip starts with its L2 caches bypassed. Both simulations receive data through a DDR2 model on the package pins. The false-sharing program enables L2 itself and writes to the preloaded lines. The model supports the reads these programs need. External writeback and analog timing remain outside the comparison.

The Sun reference retains timed RTL. The second build goes through generated Ruby, FIRRTL, HW MLIR and SystemVerilog. A passing comparison establishes agreement on the selected programs in the selected two-state configuration.
