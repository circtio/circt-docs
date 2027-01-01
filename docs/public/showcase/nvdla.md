---
title: "Recognize handwritten digits with NVIDIA NVDLA"
tags:
  - showcase
  - import
  - simulation
---

[Open the MNIST demo](https://circt.io/simulator/?runner=nvdla&demo=mnist).
The first image is a handwritten seven from the MNIST test set. A
convolutional neural network (CNN) computes ten scores. The largest
score, 64, belongs to **7**. Choose another digit above the image to
run the same weights on a different sample.

The [open NVDLA hardware](https://github.com/nvdla/hw/tree/1a65f1f5b48268accaa47c95f95c2601918be095)
executes all five layers in your browser. This example uses `nv_small` with 64 signed
8-bit multiply-accumulate lanes. NVIDIA’s [DLA product page](https://developer.nvidia.com/deep-learning-accelerator)
describes the accelerators in current devices. This simulation targets
the public RTL revision linked above.

## Try your own handwriting

1. Select **Draw**. Write one large digit with a mouse, pen or finger.
   With the keyboard, move the pen using the arrow keys. Press Space
   to start or stop a stroke. Delete clears the pad.
2. Select **Classify** or press Enter on the pad. The simulator scales
   the ink to fit a 20 × 20 box, centers its mass in a 28 × 28 image
   and sends that image to the simulated board.
3. Look at the image the network received. The bars show signed 8-bit
   scores. The vertical line is zero. Longer bars to the right mean
   higher scores. Compare their order to find the second choice.
4. Select **Draw** again to try a different shape. For example, try a
   loop with a short tail and then with a long tail. Compare the scores
   for 0, 6 and 9.

**Reset** keeps your last submitted drawing so you can step through
the same run. A sample selection or page reload discards the drawing.
The simulator keeps your handwriting local. **Share** includes only
the board settings and any selected built-in sample.

## Read the scores and feature maps

The input starts at `0x0000`. Each grayscale byte shifts right by one
bit to fit the positive INT8 range. With the seven selected, open
**Feature maps** and compare the first and fourth layers. Each thumbnail
shows one channel. Brighter pixels indicate stronger responses. Each
layer reads the preceding layer’s output from memory.

| Layer | Convolution | Output | Address |
| --- | --- | --- | --- |
| 1 | 5 × 5 | 24 × 24 × 8 | `0x2000` |
| 2 | 4 × 4, stride 2 | 11 × 11 × 16 | `0x4000` |
| 3 | 3 × 3 | 9 × 9 × 16 | `0x5000` |
| 4 | 3 × 3, stride 2 | 4 × 4 × 24 | `0x6000` |
| 5 | 4 × 4 | Ten scores | `0x7000` |

In the first four layers, the single data processor (SDP) sets negative
responses to zero. This operation is called ReLU. The final layer keeps
negative values. Open **Memory** at `0x7000` to inspect the scores for
0 through 9. For the seven, the byte at `0x7007` is `0x40` (64). The
byte at `0x7000` is `0xE0` (−32).

**Hardware verified** means that the board observed five completion
interrupts and checked all 8,240 output bytes against a separate
calculation. This includes six padding bytes after the ten scores.
Check **Prediction** against the label or the digit you drew separately.
The trained INT8 model recognized 9,940 of 10,000 images on the
standard MNIST test split. Accuracy on your drawings may differ.

The simulation takes 39,455 clocks including reset and data movement.
Select **CNN code** for the layer configuration and weight layout.
**Model source** includes the 11,848 trained weights, example images,
hardware, training script and rebuild instructions.

## Stop after the first layer

1. Select **Reset**, then open **Waveforms**. Under **Breakpoints**,
   enter `layers_done` as the signal and `1` as its value. Select **Add**.
2. Return to **System** and select **Run**. At clock 25,073, the board
   has checked 4,608 bytes. Choose **Layer 1** under **Feature maps**.
   Its eight channels respond to different parts of the strokes. The
   scores stay blank until the last layer finishes.
3. In **Waveforms**, select **Clear** under **Breakpoints**. Return to
   **System** and select **Run** to finish. To pause at a later layer
   instead, add a breakpoint with a value of `2`, `3` or `4` before
   resuming.

## Trace one bright pixel

For a closer look at one convolution, [open the filter demo](https://circt.io/simulator/?runner=nvdla&demo=filters).
The left grid shows an 8 × 8 letter A. On the right, each pixel appears
when a memory write arrives from the accelerator. Select a pixel or move
with the arrow keys to see which inputs contributed to it.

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
`ruby --disable-gems examples/nvdla/bin/nvdla demo`. This prints the
first test image. Ruby computes the first four layers and clocks an
editable eight-lane multiply-accumulate unit for the final layer.
Compare the ten printed scores with the simulator.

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
calculation checks the signed results. The sweep exercises all ten MNIST
samples and twelve single-layer filter cases.

See the [source and build notes](https://github.com/circtio/circt-workspace/tree/main/examples/nvdla)
for the memory model, [training and evaluation instructions](https://github.com/circtio/circt-workspace/tree/main/examples/nvdla#reproduce-the-model-and-accuracy)
and license. The sample images come from MNIST by Yann LeCun, Corinna
Cortes and Christopher J.C. Burges under [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/).
