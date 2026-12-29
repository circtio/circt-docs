---
title: "HDL integration and synthesis"
tags:
  - synthesis
  - compiler
---

Export Verilog to integrate a module into an HDL project or FPGA toolchain. Lower a design to a gate netlist to inspect and simulate Boolean logic and state cells. The import path accepts existing HDL for compilation and optional Ruby generation.

| Task | Guide |
| --- | --- |
| Generate a Verilog module and check its ports | [Verilog export](./verilog-export.md) |
| Reuse an HDL block or generate editable Ruby | [Import and regeneration](./legacy-ip-integration.md) |
| Inspect gates, nets and flip-flops | [Gate synthesis](./gate-synthesis.md) and [parallel simulation](../simulation/gate-level-simulation.md) |
| Synthesize for a target device and check timing | [FPGA workflow](./fpga-workflows.md) |

All four workflows use the [pinned compiler](../installation/dev-environment.md). Compiler verification checks that the design is well formed. Replay the same [test vectors](../basics/testing-with-rspec.md) before and after conversion to check behavior.

**Reference** · [HDL export](../reference/export.md)
