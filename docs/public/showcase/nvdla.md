---
title: "Find edges with NVIDIA NVDLA"
tags:
  - showcase
  - import
  - simulation
---

[Open the filter demo](https://circt.io/simulator/?runner=nvdla&demo=filters).
The left grid shows an 8 × 8 letter A. On the right, each pixel appears
when a memory write arrives from the accelerator. Select a pixel or move
with the arrow keys to see which inputs contributed to it.

The [open NVDLA hardware](https://github.com/nvdla/hw/tree/1a65f1f5b48268accaa47c95f95c2601918be095)
implements several operations used in neural networks. This example
configures one direct convolution on `nv_small`, which has 64 signed
8-bit multiply-accumulate lanes. NVIDIA’s [DLA product page](https://developer.nvidia.com/deep-learning-accelerator)
describes the accelerators in current devices. This simulation targets
the public RTL revision linked above.

## Trace one bright pixel

Choose **Identity**. The center coefficient is 1 and the other eight are
zero, so the output matches the input. Choose **Edges** and select pixel
(3, 0), the first bright square in the top row. Its 3 × 3 neighborhood
includes three zeros above the image. Multiply matching entries in these
two arrays and add the products.

```text
Input values           Edge filter

 0    0    0           -1   -1   -1
 8   48   48           -1    8   -1
48   48   48           -1   -1   -1
```

The center contributes 8 × 48 = 384. Its neighbors subtract 200, leaving
184. The largest signed 8-bit number is 127. The display shows **Sum 184**
and **INT8 127**. In a uniform patch, all the products cancel. Try
**Sharpen** for a filter that preserves the original value in a uniform
patch.

## Inspect a second output channel

Keep pixel (3, 0) selected. Choose **Output 1** and **Input 6** above the
grids. The middle grid now shows the nine coefficients connecting this
input to this output. **Slice** is the contribution of that input alone.

| Input channel | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Contribution | 16 | 16 | 11 | 2 | 7 | 12 | −17 | −8 |

The eight contributions add to 39. Changing the input selector lets you
inspect each term while the sum and stored byte stay at 39. Try **Output
4** at the same pixel to see a sum of 523 clipped to 127.

The filter buttons change the weights for output 0 and rerun the layer.
The channel selectors inspect the current memory without advancing the
clock. **Verified** requires a completion interrupt and correct results in
all 512 output bytes.

## Follow the transfers

The host first waits for the internal convolution buffer to clear.
Then it writes 70 registers over the control bus. Select **Layer code**
to see the filter coefficients and the configuration program.

| Memory address | Data | Transfers |
| --- | --- | ---: |
| `0x000` | Eight signed inputs at each pixel | 64 reads |
| `0x400` | Eight sets of 3 × 3 × 8 weights and alignment padding | 80 reads |
| `0x800` | Eight signed results at each pixel | 64 writes |

The convolution DMA fetches words from AXI memory. The sequence
controller delivers data and weights to two multiply arrays. The
accumulator combines partial results and the single data processor
converts them to INT8. Each write carries the eight results for one
pixel. Open **Memory** at `0x818` to find pixel (3, 0). Its first byte is
`0x7F` for the edge filter.

The final start write occurs at clock 8,453 and the interrupt at 9,672
with this board’s clock and response timing. The difference of 1,219
clocks includes the data transfers. It excludes reset, buffer clearing
and configuration.

## Check the hardware in Ruby

From the [workspace](../installation/dev-environment.md), run
`ruby --disable-gems examples/nvdla/bin/nvdla demo`. This steps one
editable multiply-accumulate unit in the Ruby interpreter. With all
eight lanes enabled, the dot product is −31. Mask the high four lanes
to get −3 or the low four lanes to get −28.

To check the full design, install the pinned compiler, Verilator 5.048,
a C++ compiler, Make, cpp, Perl and Python with `pyslang==10.0.0`. Set
`CIRCT_SLANG_PYTHON` to the Python interpreter with that package.

```sh
git submodule update --init --depth 1 -- examples/nvdla/reference
work=$(mktemp -d)
bundle exec circt examples nvdla verify --system
bundle exec circt examples nvdla compare --system --out "$work/pair"
bundle exec circt examples nvdla replay --build "$work/pair" --out "$work/all" --sweep
```

The reference uses NVIDIA’s generated Verilog with its FPGA memory
models. The second build exports the complete editable Ruby hierarchy
through FIRRTL. Both receive the same requests. The comparison checks
each accepted transaction at the same clock, and a separate Ruby
calculation checks the signed results. The sweep combines three filters
with four input tensors. It exercises the direct INT8 path.

See the [source and build notes](https://github.com/circtio/circt-workspace/tree/main/examples/nvdla)
for the memory model, license, and instructions for editing the circuit.
