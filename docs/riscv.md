# RISC-V RV32 in RHDL (Linux + xv6)

Current manual · [RISC-V RV32 cores, devices and operating system boot](public/reference/risc-v.md)

Use this index to find a section from an earlier edition.

| Previous section | Current location |
| --- | --- |
| <a name="cpu-overview"></a>CPU overview | [RISC-V RV32 cores, devices and operating system boot · Processor interface](public/reference/risc-v.md#processor-interface) |
| <a name="what-this-page-covers"></a>What this page covers | [RISC-V RV32 cores, devices and operating system boot](public/reference/risc-v.md) |
| <a name="quick-start"></a>Quick start | [RISC-V RV32 cores, devices and operating system boot · Guest images and entry points](public/reference/risc-v.md#guest-images-and-entry-points) |
| <a name="0-install-dependencies"></a><a name="1-build-native-backends"></a>0. Install dependencies | [Workspace verification · Dependencies](contributing/verification.md#dependencies) |
| <a name="2-build-software-artifacts"></a>2. Build software artifacts | [RISC-V guest images and integration checks · Source layout and isolation](contributing/boards-risc-v.md#source-layout-and-isolation) |
| <a name="3-run"></a>3. Run | [RISC-V RV32 cores, devices and operating system boot · Guest images and entry points](public/reference/risc-v.md#guest-images-and-entry-points) |
| <a name="cli-behavior-rhdl-examples-riscv"></a><a name="core-defaults"></a><a name="mode-defaults"></a>CLI behavior (rhdl examples riscv) | [RISC-V RV32 cores, devices and operating system boot · Runner selection](public/reference/risc-v.md#runner-selection) |
| <a name="xv6-mode"></a>xv6 mode | [RISC-V RV32 cores, devices and operating system boot · xv6 loading and console](public/reference/risc-v.md#xv6-loading-and-console) |
| <a name="linux-mode"></a><a name="rtl-modes---mode-verilog----mode-circt"></a>Linux mode | [RISC-V RV32 cores, devices and operating system boot · Linux handoff](public/reference/risc-v.md#linux-handoff) |
| <a name="software-tree-layout"></a>Software tree layout | [RISC-V guest images and integration checks · Source layout and isolation](contributing/boards-risc-v.md#source-layout-and-isolation) |
| <a name="linux-workflow"></a>Linux workflow | [RISC-V RV32 cores, devices and operating system boot · Linux handoff](public/reference/risc-v.md#linux-handoff) |
| <a name="source--patches"></a>Source + patches | [RISC-V guest images and integration checks · Source layout and isolation](contributing/boards-risc-v.md#source-layout-and-isolation) |
| <a name="build-command"></a><a name="runtime-handoff-details"></a>Build command | [RISC-V guest images and integration checks · Linux build](contributing/boards-risc-v.md#linux-build) |
| <a name="xv6-workflow"></a>xv6 workflow | [RISC-V RV32 cores, devices and operating system boot · xv6 loading and console](public/reference/risc-v.md#xv6-loading-and-console) |
| <a name="current-core-and-isa-surface"></a>Current core and ISA surface | [RISC-V RV32 cores, devices and operating system boot · Extension coverage](public/reference/risc-v.md#extension-coverage) |
| <a name="core-options"></a><a name="supported-isaextensions-current-project-surface"></a>Core options | [RISC-V RV32 cores, devices and operating system boot · Runner selection](public/reference/risc-v.md#runner-selection) |
| <a name="test-entry-points"></a>Test entry points | [RISC-V guest images and integration checks · Test entry points](contributing/boards-risc-v.md#test-entry-points) |
| <a name="web-simulator-integration"></a>Web simulator integration | [RISC-V RV32 cores, devices and operating system boot · Web presets and diagnosis](public/reference/risc-v.md#web-presets-and-diagnosis) |
| <a name="troubleshooting"></a>Troubleshooting | [RISC-V RV32 cores, devices and operating system boot · Web presets and diagnosis](public/reference/risc-v.md#web-presets-and-diagnosis) |
| <a name="full-architecture-reference"></a>Full architecture reference | [RISC-V RV32 cores, devices and operating system boot · Processor interface](public/reference/risc-v.md#processor-interface) |
| <a name="architecture-overview"></a>Architecture overview | [RISC-V RV32 cores, devices and operating system boot · Processor interface](public/reference/risc-v.md#processor-interface) |
| <a name="single-cycle-architecture"></a><a name="datapath-sketch"></a><a name="main-blocks"></a><a name="debugstate-visibility"></a>Single-cycle architecture | [RISC-V RV32 cores, devices and operating system boot · Single-cycle datapath](public/reference/risc-v.md#single-cycle-datapath) |
| <a name="5-stage-pipeline-architecture"></a><a name="pipeline-stages"></a><a name="pipeline-state-and-glue-blocks"></a>5-stage pipeline architecture | [RISC-V RV32 cores, devices and operating system boot · Five-stage pipeline](public/reference/risc-v.md#five-stage-pipeline) |
| <a name="hazard-behavior"></a>Hazard behavior | [RISC-V RV32 cores, devices and operating system boot · Forwarding, stalls and redirects](public/reference/risc-v.md#forwarding-stalls-and-redirects) |
| <a name="platform-and-memorymmio-model"></a>Platform and memory/MMIO model | [RISC-V RV32 cores, devices and operating system boot · Physical memory and devices](public/reference/risc-v.md#physical-memory-and-devices) |
| <a name="privilege-traps-and-virtual-memory"></a>Privilege, traps, and virtual memory | [RISC-V RV32 cores, devices and operating system boot · Privilege, CSR state and traps](public/reference/risc-v.md#privilege-csr-state-and-traps) |
| <a name="linux-boot-loading-model"></a>Linux boot loading model | [RISC-V RV32 cores, devices and operating system boot · Linux handoff](public/reference/risc-v.md#linux-handoff) |
| <a name="instruction-encoding-reference"></a><a name="base-instruction-formats"></a><a name="core-base-classes"></a>Instruction encoding reference | [RISC-V RV32 cores, devices and operating system boot · Instruction encodings](public/reference/risc-v.md#instruction-encodings) |
| <a name="extension-subsets-currently-exercised"></a>Extension subsets currently exercised | [RISC-V RV32 cores, devices and operating system boot · Extension coverage](public/reference/risc-v.md#extension-coverage) |
| <a name="runner-architecture-notes"></a>Runner architecture notes | [RISC-V RV32 cores, devices and operating system boot · Runner selection](public/reference/risc-v.md#runner-selection) |

[Guides](public/index.md) · [Technical reference](public/reference/index.md) · [Contributor procedures](contributing/index.md)
