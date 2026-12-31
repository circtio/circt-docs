# RISC-V RV32 in RHDL (Linux + xv6)

> [!NOTE]
> **This page has moved.** Read [RISC-V reference](public/reference/risc-v.md) instead.

This old address is kept so that existing links still work. If you followed a link to a section, find its new location in the table.

| Old section | New location |
| --- | --- |
| <a name="cpu-overview"></a>CPU overview | [RISC-V reference · Pins](public/reference/risc-v.md#pins) |
| <a name="what-this-page-covers"></a>What this page covers | [RISC-V reference](public/reference/risc-v.md) |
| <a name="quick-start"></a>Quick start | [RISC-V devices and operating systems · Boot an operating system](public/reference/risc-v-systems.md#boot-an-operating-system) |
| <a name="0-install-dependencies"></a><a name="1-build-native-backends"></a>0. Install dependencies | [Workspace verification · Dependencies](contributing/verification.md#dependencies) |
| <a name="2-build-software-artifacts"></a>2. Build software artifacts | [RISC-V guest images and integration checks · Source layout and isolation](contributing/boards-risc-v.md#source-layout-and-isolation) |
| <a name="3-run"></a>3. Run | [RISC-V devices and operating systems · Boot an operating system](public/reference/risc-v-systems.md#boot-an-operating-system) |
| <a name="cli-behavior-rhdl-examples-riscv"></a><a name="core-defaults"></a><a name="mode-defaults"></a>CLI behavior (rhdl examples riscv) | [RISC-V devices and operating systems · Ways to run it](public/reference/risc-v-systems.md#ways-to-run-it) |
| <a name="xv6-mode"></a>xv6 mode | [RISC-V devices and operating systems · xv6](public/reference/risc-v-systems.md#xv6) |
| <a name="linux-mode"></a><a name="rtl-modes---mode-verilog----mode-circt"></a>Linux mode | [RISC-V devices and operating systems · Linux](public/reference/risc-v-systems.md#linux) |
| <a name="software-tree-layout"></a>Software tree layout | [RISC-V guest images and integration checks · Source layout and isolation](contributing/boards-risc-v.md#source-layout-and-isolation) |
| <a name="linux-workflow"></a>Linux workflow | [RISC-V devices and operating systems · Linux](public/reference/risc-v-systems.md#linux) |
| <a name="source--patches"></a>Source + patches | [RISC-V guest images and integration checks · Source layout and isolation](contributing/boards-risc-v.md#source-layout-and-isolation) |
| <a name="build-command"></a><a name="runtime-handoff-details"></a>Build command | [RISC-V guest images and integration checks · Linux build](contributing/boards-risc-v.md#linux-build) |
| <a name="xv6-workflow"></a>xv6 workflow | [RISC-V devices and operating systems · xv6](public/reference/risc-v-systems.md#xv6) |
| <a name="current-core-and-isa-surface"></a>Current core and ISA surface | [RISC-V reference · Extensions](public/reference/risc-v.md#extensions) |
| <a name="core-options"></a><a name="supported-isaextensions-current-project-surface"></a>Core options | [RISC-V devices and operating systems · Ways to run it](public/reference/risc-v-systems.md#ways-to-run-it) |
| <a name="test-entry-points"></a>Test entry points | [RISC-V guest images and integration checks · Test entry points](contributing/boards-risc-v.md#test-entry-points) |
| <a name="web-simulator-integration"></a>Web simulator integration | [RISC-V devices and operating systems · In the browser](public/reference/risc-v-systems.md#in-the-browser) |
| <a name="troubleshooting"></a>Troubleshooting | [RISC-V devices and operating systems · In the browser](public/reference/risc-v-systems.md#in-the-browser) |
| <a name="full-architecture-reference"></a>Full architecture reference | [RISC-V reference · Pins](public/reference/risc-v.md#pins) |
| <a name="architecture-overview"></a>Architecture overview | [RISC-V reference · Pins](public/reference/risc-v.md#pins) |
| <a name="single-cycle-architecture"></a><a name="datapath-sketch"></a><a name="main-blocks"></a><a name="debugstate-visibility"></a>Single-cycle architecture | [RISC-V reference · Single-cycle processor](public/reference/risc-v.md#single-cycle-processor) |
| <a name="5-stage-pipeline-architecture"></a><a name="pipeline-stages"></a><a name="pipeline-state-and-glue-blocks"></a>5-stage pipeline architecture | [RISC-V reference · Pipelined processor](public/reference/risc-v.md#pipelined-processor) |
| <a name="hazard-behavior"></a>Hazard behavior | [RISC-V reference · When instructions depend on each other](public/reference/risc-v.md#when-instructions-depend-on-each-other) |
| <a name="platform-and-memorymmio-model"></a>Platform and memory/MMIO model | [RISC-V devices and operating systems · Devices](public/reference/risc-v-systems.md#devices) |
| <a name="privilege-traps-and-virtual-memory"></a>Privilege, traps, and virtual memory | [RISC-V reference · Privilege levels and faults](public/reference/risc-v.md#privilege-levels-and-faults) |
| <a name="linux-boot-loading-model"></a>Linux boot loading model | [RISC-V devices and operating systems · Linux](public/reference/risc-v-systems.md#linux) |
| <a name="instruction-encoding-reference"></a><a name="base-instruction-formats"></a><a name="core-base-classes"></a>Instruction encoding reference | [RISC-V reference · Instructions](public/reference/risc-v.md#instructions) |
| <a name="extension-subsets-currently-exercised"></a>Extension subsets currently exercised | [RISC-V reference · Extensions](public/reference/risc-v.md#extensions) |
| <a name="runner-architecture-notes"></a>Runner architecture notes | [RISC-V devices and operating systems · Ways to run it](public/reference/risc-v-systems.md#ways-to-run-it) |

[Guides](public/index.md) · [Technical reference](public/reference/index.md) · [Contributor procedures](contributing/index.md)
