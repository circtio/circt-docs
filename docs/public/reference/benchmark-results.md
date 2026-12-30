---
title: "Past benchmark results"
tags:
  - reference
  - simulation
  - performance
---

These are records of measurements made in the past, to show why some decisions were made. The software has changed since then, so don't expect the same numbers. To measure the current version, see [Simulation performance](./performance.md#run-the-benchmarks).

## Model formats: JSON and binary

Models used to be saved as JSON. This test compared JSON (revision `0fc3d6f8`) with the binary format that replaced it (`ff604f1a`). In each cell, the JSON result is first.

| Design | Input bytes | Cold export ms | Repeat export ms | First load ms | Cached load ms | 100k ticks ms | Peak MiB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Counter | 2,561 → 733 | 208 → 244 | 1.31 → 0.69 | 80 → 80 | 0.32 → 0.19 | 1.43 → 1.40 | 48.8 → 47.3 |
| CPU8 | 82,272 → 22,600 | 270 → 306 | 30.98 → 8.48 | 211 → 187 | 3.96 → 1.64 | 14.40 → 14.44 | 52.0 → 49.6 |
| MOS 6502 | 513,395 → 86,695 | 581 → 621 | 207.06 → 47.55 | 1,313 → 1,392 | 21.57 → 6.92 | 58.59 → 54.34 | 74.3 → 65.7 |

The binary files were 71 to 83% smaller. Creating one for the first time took 36 to 40 ms longer, but repeating it and loading it again were much faster. The speed of the simulation itself hardly changed.

> **How it was measured:** medians of 12 pairs of runs on one AMD EPYC 7763 processor, with Ubuntu 24.04, Ruby 3.3.14, Rust 1.101.0 and `firtool-1.143.0`. Each run started with an empty temporary directory.

A second test looked at the size of the MLIR after source locations were added to it, and at the time needed to read it.

| Design | MLIR bytes, earlier → later | Location bytes | Median host read ms | Plan plus manifest bytes |
| --- | --- | ---: | ---: | ---: |
| Counter | 1,352 → 1,527 | 175 | 32.3 | 2,413 |
| CPU8 | 57,969 → 65,059 | 3,968 | 48.1 | 24,748 |
| MOS 6502 | 495,626 → 511,674 | 11,976 | 138.5 | 90,573 |

> **How it was measured:** medians of nine separate runs for each design on an AMD EPYC 9V74.

## Compile time for many registers

The native compiler writes one large function that calculates the next value of every register. For a design with thousands of registers, that function took a very long time to compile. Splitting it into smaller ones solved the problem.

This test used a SPARC64 design with 6,914 register inputs.

| Inputs per function | Functions | Source bytes | Compile s | Peak GiB | 4,096 clocks s |
| --- | ---: | ---: | ---: | ---: | ---: |
| All | 1 | 6,347,605 | 881.74 | 14.78 | 2.093 |
| 256 | 28 | 7,891,935 | 219.10 | 1.05 | 2.071 |
| 512 | 14 | 7,287,677 | 201.22 | 1.17 | 2.076 |
| 1,024 | 7 | 7,043,559 | 345.47 | 1.68 | 2.075 |

Functions with at most 256 inputs needed the least memory, 1.05 GiB instead of 14.78, and compiled in a quarter of the time. This is the size the [compiler](https://github.com/circtio/circt-runtime/blob/main/ir/ir_compiler/src/core.rs) uses. The simulation ran at the same speed, and all versions gave the same results.

> **How it was measured:** one AMD EPYC 7763, optimization level 2, 64 code generation units and empty caches. Compile time and memory come from one run. The time for 4,096 clocks is the median of three.

## Memory use of waveforms

An earlier version didn't release the memory used for waveforms. Reading 128 waveforms of 1 MiB made the program grow by about 130 MiB. After the fix, it grew by 2 MiB on Ruby 3.3 and not at all on Ruby 3.1. [Automated tests](https://github.com/circtio/circt-workspace/blob/main/spec/rhdl/sim/native/abi_spec.rb) now check this.

> **How it was measured:** revisions `333013ac` and `4ce2c05e`, each in a new process, after three warm-up reads.

## Game Boy display in the browser

This test measured how long each frame took while different panels of the web simulator were open, with recording off and then on.

| Tab and ID | Main ms, off → on | Worker ms, off → on |
| --- | --- | --- |
| I/O `ioTab` | 1.28 → 1.78 | 6.37 → 6.49 |
| Components `componentTab` | 2.02 → 2.29 | 6.32 → 6.55 |
| Waveform `vcdTab` | 1.61 → 2.54 | 6.72 → 6.75 |
| Schematic `componentGraphTab` | 2.41 → 5.27 | 6.59 → 9.20 |
| Memory `memoryTab` | 1.42 → 1.71 | 6.31 → 6.42 |
| Editor `editorTab` | 1.29 → 1.54 | 6.62 → 6.55 |

The two times overlap, so don't add them. The schematic was the most expensive panel by far when recording was on.

In a separate test, all 600 frames were shown exactly once each, in 10.033 seconds. Without waiting for the screen, the engines reached these speeds.

| Engine | Frames per second |
| --- | ---: |
| Verilator with scheduling | 180.55 |
| Verilator | 14.59 |
| Arcilator | 6.67 |

> **How it was measured:** Chromium 145 on an AMD EPYC 9V45, with one run of 600 frames for each setting.
