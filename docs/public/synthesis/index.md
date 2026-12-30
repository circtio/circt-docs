---
title: "Import, export and synthesis"
tags:
  - synthesis
  - compiler
---

These guides cover moving a design between Ruby and other hardware tools. You can export Verilog for an FPGA project, bring existing Verilog or VHDL into Ruby, or break a design down into individual gates.

| What you want to do | Guide |
| --- | --- |
| Export a component as Verilog | [Export Verilog](./verilog-export.md) |
| Use or edit existing Verilog or VHDL | [Import Verilog and VHDL](./legacy-ip-integration.md) |
| See the gates and flip-flops in a design | [Gate synthesis](./gate-synthesis.md) |
| Prepare a design for an FPGA board | [Run a design on an FPGA](./fpga-workflows.md) |

All four need the [compiler](../installation/dev-environment.md). The compiler checks that a design is well formed, but it can't tell whether the design does what you want. To check that, run the same [test vectors](../basics/testing-with-rspec.md) before and after each conversion.

**Reference** · [Import and export formats](../reference/export.md)
