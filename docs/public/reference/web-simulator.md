---
title: "Web simulator runtime and controls"
tags:
  - reference
  - simulation
  - browser
---

The [web simulator](https://circt.io/simulator/) loads an execution plan, a compatible WebAssembly module and any media required by the selected board. The **cycle count** measures completed work. A display refresh, a VCD sample and a CPU instruction can each span a different number of cycles.

For a first board trace, [stop the Apple II on a store](../simulation/browser-simulation.md#trace-a-6502-store-and-instruction-fetch). For a design of your own, export a plan from Ruby and use **Generic IR**. To reproduce a book chapter in a page, see [embedded circuit checkpoints](../tools/embedding.md#reproduce-a-chapter-checkpoint). Each embed has its own instance, probes, stimulus and history.

## Load a Ruby circuit

A toggle flip-flop changes its output on every rising edge. It makes a useful check of the simulator's breakpoint and sampling behavior. A hundred clocks later it returns to the original value. A debugger that checked only the end of that batch would miss the first transition.

Save the following as `toggle.rb` and run `bundle exec ruby toggle.rb` with the [workspace compiler](../installation/dev-environment.md). The program emits a plan for the browser interpreter. It needs no native simulator build.

<!-- test:compiled -->
```ruby
require 'circt/dsl'
require 'circt/sim/rust'

class Toggle < CIRCT::SequentialComponent
  include CIRCT::DSL::Sequential
  input :clk
  output :q

  sequential clock: :clk do
    q <= ~q
  end
end

design = CIRCT.compile(Toggle, frontend: :ruby, top: 'Toggle')
plan = CIRCT::Sim::Native::IR::Plan.compile(
  design, backend: :interpreter, target: 'wasm32-unknown-unknown'
)
File.binwrite('toggle.rhdp', plan.bytes)
puts plan.model_id
```

1. In the runner selector choose **Generic IR Runner**. In **Settings → IR source**, select `toggle.rhdp` and wait for the metadata to appear. Choose **Load**. Confirm that the backend is **Interpreter**.
2. Set **Clock** to `clk`, **Step size** to 1 and **Cycles per frame** to 100. In **Waveforms**, add `q` to **Watches**. Under **Breakpoints**, enter `q` with value `1` and choose **Add**.
3. In **Trace settings** choose **Start**, then **Run**. The worker stops at cycle 1 with `q = 1`. Under **Breakpoints** choose **Clear**, then **Step**. The value falls to zero at cycle 2.
4. **Stop** the recording and choose **Save VCD**. With `clk (forced)` the trace contains both the high and low phases. Find the two rising edges and the corresponding changes of `q`.

The file picker populates the source field. **Load** or **Initialize simulator** creates the machine. A local plan provides a signal directory. Source listings and routed schematics require additional design artifacts. For an example with those artifacts, switch back to a packaged board.

## Runner presets

Use `?runner=ID` to open a packaged board. The URL selects a built-in runner. An unknown ID falls back to normal startup. Apple II is the default. A board's `runner` ID is independent of an embedded circuit's [`preset`](../tools/embedding.md#views-and-inputs).

| Runner | Initial state | Engines |
| --- | --- | --- |
| Generic IR | User-selected `.rhdp` or legacy runtime JSON. The sample selector includes the CPU8 design. | Interpreter |
| [`cpu`](https://circt.io/simulator/?runner=cpu) | CPU8 loads `conway_glider_80x24.bin` at zero and starts at `0x20`. The preset specifies steps of 100 and batches and refresh intervals of 2,000 cycles. | Compiler by default, Interpreter |
| [`mos6502`](https://circt.io/simulator/?runner=mos6502) | The CPU restores `karateka_mem.rhdlsnap`, including the starting PC. | Compiler by default, Interpreter |
| [`apple2`](https://circt.io/simulator/?runner=apple2) | AppleIIGo system ROM and `karateka_mem.bin` at zero, starting PC `0xB82A`. Color, high resolution and **Follow PC** start enabled. | Compiler by default, Interpreter, Arcilator, Verilator |
| [`gameboy`](https://circt.io/simulator/?runner=gameboy) | DMG firmware, `pop.gb` and a matching [hardware checkpoint](#game-boy-runner) where available. Playback starts automatically. | Verilator by default, Compiler, Interpreter, Arcilator |
| [`ao486`](https://circt.io/simulator/?runner=ao486&demo=dos) | The [HDL board](../showcase/ao486.md#boot-the-board) boots the read-only MS-DOS 6.22 floppy. The System map follows all 17 hardware blocks and the external DDR bus. Both ROMs and the disk load automatically. One PS/2 Backspace skips the startup wait. **Reset** rearms the key. | Verilator |
| [`ao486_cpu`](https://circt.io/simulator/?runner=ao486_cpu&demo=dos-cpu) | The AO486 CPU and compiled PC peripherals boot the same DOS disk with a shortened BIOS path. Existing `?runner=ao486&board=cpu` links also select this model. | Verilator |
| [`sparc64`](https://circt.io/simulator/?runner=sparc64&demo=triangle) | The W1 cores draw alternating rows of a [Sierpiński triangle](../showcase/sparc64.md) in shared RAM. Each core checks its 64 rows before the guest signals completion. | Verilator |
| [`riscv_pipeline`](https://circt.io/simulator/?runner=riscv_pipeline&demo=pipeline) | The five-stage RV32 CPU executes a serial echo program. Send a line at `Echo >` to follow it through the UART. | Interpreter |
| [`riscv`](https://circt.io/simulator/?runner=riscv) | xv6 kernel and filesystem with UART I/O. The kernel and initial PC are at `0x80000000`. | Compiler by default, Interpreter, Arcilator, Verilator |
| [`riscv_linux`](https://circt.io/simulator/?runner=riscv_linux) | Linux bootstrap, kernel, initramfs and device tree with UART I/O. Initial PC `0x803FF000`. | Compiler by default, Interpreter, Arcilator, Verilator |

The AO486 and SPARC64 WebAssembly models start from the editable Ruby
in the workspace. The builds run the [54 AO486 modules](https://github.com/circtio/circt-workspace/tree/main/examples/ao486/raised)
and [490 SPARC64 modules](https://github.com/circtio/circt-workspace/tree/main/examples/sparc64/raised/s1_top)
through FIRRTL, CIRCT and Verilator. The browser uses the SPARC64 CPU and
bridge (`s1_top`). The [W1 integration test](../showcase/sparc64.md)
adds the board interconnect and arbiter.

To check which sources produced a model, open its
[AO486 build record](https://github.com/circtio/circt-web/blob/main/assets/ao486/provenance.json)
or [SPARC64 build record](https://github.com/circtio/circt-web/blob/main/assets/sparc64/provenance.json).
Each record identifies the Ruby sources and module count, the FIRRTL, MLIR
and emitted SystemVerilog, and the C++ code that connects the CPU pins to
the browser. A change to that adapter can affect the keyboard or memory
bus even when the CPU is unchanged.

From the matching workspace checkout, compare the hardware and component
tree with a fresh Ruby compilation. This also regenerates and checks the
pin tables and Verilator wrappers. Omit `--fresh` for a tool-free check
of the source files, build inputs and shipped pins.

```sh
bundle exec ruby packages/circt-web/tools/raised_board.rb "$PWD" --fresh
```

**Compiler (AOT)** loads a precompiled module for the board. An explicit backend choice can carry over to a new runner if it supports that engine. Check the selected backend after switching. Tracing starts disabled on the supplied presets.

The RISC-V assets live under `assets/fixtures/riscv/software/bin/`. The xv6 preset uses `xv6_kernel.bin` and `xv6_fs.img`. Linux loads `linux_kernel.bin` at `0x80400000`, `linux_initramfs.cpio` at `0x84000000`, `linux_virt.dtb` at `0x87F00000` and `linux_bootstrap.bin` at the initial PC. A preset can remain selectable in a build without the guest images. In **System**, expand **Runner signals and event log** to check for load failures.

## Clock and run control

**Step size** is the number of requested ticks. **Cycles per frame** caps an interactive batch. **UI interval (cycles)** sets the progress needed between debugger refreshes. A larger batch can improve throughput at the cost of pause latency. A longer UI interval reduces redraws. Neither sets a physical clock frequency.

| Control | Effect on resident machines |
| --- | --- |
| **Run** | Submit one batch at a time. With breakpoints active, test the named signals after each completed cycle and stop at the first equal value. |
| **Pause** | Stop issuing new batches. A submitted batch can still finish. Read the cycle counter again before changing memory. |
| **Step** | Advance the requested count in fragments. A step can pass through a matching breakpoint. Use **Run** for a conditional stop. |
| **Reset** | Reset the machine and its trace according to the runner. A runner change creates a new session and prevents late replies from updating it. |

The [worker](https://github.com/circtio/circt-web/blob/main/app/components/sim/workers/machine.ts) starts with an interactive limit of 4,096 cycles, or 64 with breakpoints. Its adaptive limits target roughly 12 ms per batch, grow by at most a factor of two per update and cap at 65,536. A configured smaller batch still applies.

For a generic design, **Clock** lists candidate signals. A `forced` clock corresponds to a known process clock. The simulator sets the previous clock low, drives high, performs a forced tick and settles low again. A `driven` clock toggles the external signal through low, high and low phases so that derived clocks propagate. Choosing `(none)` uses the runtime's ordinary tick operation. Board-specific runners can advance the system through their own clock API.

## Watches and trace timing

Use **Watches** for the most recent values and **Breakpoints** for a stop condition. Filter names by typing part of a signal, then choose a suggestion and press **Enter** or **Add**. The trace contains history. A watch remains readable without recording.

**Start** begins capture. **Stop** retains the current recording, **Clear** discards it and **Save VCD** downloads it. **Start trace** in **Schematic** and **Start** in **Trace settings** control the same recording. Capture continues when **Waveforms** is hidden.

| Source | Sampling boundary | Consequence |
| --- | --- | --- |
| Interpreter and Compiler | The runtime provides incremental VCD data to the debugger. Explicit clock driving can record several evaluations per tick. A board run can advance a batch before the next capture. | Relate timestamps to the clock transitions in the file. |
| Arcilator and Verilator | The [sampled pin recorder](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/sampled_pin_trace.ts) captures initial values and changes on the exported board pins at published batch boundaries. | A pulse contained inside a batch can disappear. Shorten the batch, set a breakpoint or step one tick at a time. |
| Game Boy | Playback can publish several batches in one refresh. Recording uses the joypad level actually clocked by each accepted batch. | The final readout can show a later value than an earlier sample from the same repaint. Discarded work contributes no samples. |

In a sampled-pin trace, `#N` is a sample index. The default `1ns` timescale gives viewers an ordering convention. It cannot establish a physical pulse width. The recorder resolves exported inputs and outputs with widths from 1 to 32 bits. The VCD header declares all available pins up front, and each capture emits changes for selected pins. The displayed change count can differ from both the sample count and the number of cycles.

## Schematics and signal identity

**System → Diagram** and **Hierarchy** share the block model. Select a device and follow nested blocks, or search by instance path, signal or module. The **Signals** panel shows sampled values. **Source** can open the definition and the instance in its parent, including Ruby and generated HDL where available. A selected signal takes you to its declaration or assignment. **Show in schematic** opens the corresponding wiring. The [schematic bundle](./diagrams.md#interactive-schematic-format) maps each instance path and local net to a runtime `live_name` where possible. On Apple II, the CPU's local `debug_pc` output appears as `cpu__debug_pc` in the flattened signal list. The board exposes `pc_debug` at its boundary.

In **Schematic**, search for a local signal or module name, or an exact compiled signal name. Repeat a partial search to cycle through matches. Selecting a wire or pin highlights the route. A routed entry in **Live Signals** recenters it. Read the selected width and value, then inspect **Wire & port connections** for source and target pins. A missing runtime binding can leave a visible route without a measured value.

**Group outlines** shows system and microarchitecture boundaries on the canvas and minimap. The two layers have individual switches. Hiding them leaves the circuit positions and routing intact. **Fit** shows the complete graph. **Center** returns to the selection. **Reset** in the schematic toolbar restores the initial viewport. The header **Reset** acts on the circuit. Open a child by double-clicking it or selecting **Open module**. **Up** and **Top** return to the parent or root. The [navigation guide](../simulation/browser-simulation.md#schematic-navigation) lists keyboard and touch controls.

To distinguish the instruction address from an active data transfer, compare these observations from the bundled Apple II program with **Compiler (AOT)**. At both points the next opcode is `AD 62 C0`, a load from `$C062`. The preceding store still owns the bus at the first point.

| Cycle | `pc_debug` | `cpu_addr` | `cpu_we` | Interpretation |
| --- | --- | --- | --- | --- |
| 65 | `0xB7EF` | `0x0046` | 1 | Final write of `STA $46`. `ram_we` is low at this phase of the shared RAM clock. |
| 66 | `0xB7EF` | `0xB7EF` | 0 | Opcode read for `LDA $C062`. |

The [Apple II guide](../showcase/apple-ii-system.md) explains the CPU and video phases. The archived [I/O](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/io.png), [waveform](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/signals.png), [memory](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/memory.png), [component](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/explorer.png) and [schematic](https://github.com/circtio/circt-docs/blob/main/docs/screenshots/schematic.png) views show the same inspection sequence.

## Memory and snapshots

**Memory** requests an address window of up to 64 KiB and shares the bytes between the hex and disassembly views. Enter **Start** and **Length** and select **Refresh**. Turn off **Follow PC** to keep an address in view while the program advances. A source map can annotate disassembly when supplied. **Write** accepts an address and a single byte on supported runners. Pause and re-read the location after editing it.

| Apple II operation | Stored state |
| --- | --- |
| **Save dump** | Binary RAM image and a browser-local copy. **Load last saved** reads that local copy. |
| **Download snapshot** | A portable `.rhdlsnap` file with encoded bytes, load offset, metadata and an optional starting PC. |
| **Load dump or snapshot** | Read the selected local file or fixture. Specify **Offset** for a raw image. Confirm the restored memory and PC before running. |
| **Reset to vector** | Apply an optional hexadecimal address such as `0xB82A` or `$B82A`. **Load Karateka dump** handles the bundled image and its starting PC. |

The [snapshot reader](https://github.com/circtio/circt-web/blob/main/app/components/apple2/lib/snapshot.ts) recognizes `rhdl.apple2.ram_snapshot` and `rhdl.memory.snapshot`. Version 1 stores `dataB64`, `offset`, `length`, `label`, timestamps and optional `startPc`. It rejects unknown explicit kinds, newer versions or invalid image data. A RAM image alone cannot reconstruct all registers and peripheral state. The [Game Boy checkpoint](#game-boy-runner) uses a different state format.

## Browser terminal

Open **Terminal** in the header. Enter one command per line. Quote arguments containing spaces. The [dispatcher](https://github.com/circtio/circt-web/blob/main/app/components/terminal/controllers/dispatcher.ts) sends commands to the current browser session. For the separate terminal debugger launched by `circt tui` see [terminal controls](./debugging.md#terminal-controls).

| Command | Operation |
| --- | --- |
| `help`, `status` | List commands and inspect the active session. |
| `runner ID`, `runner ID select` | Load a runner immediately, or change only the selection. Use the preset IDs above or `generic`. |
| `backend ID` | Request a supported `interpreter`, `compiler`, `verilator` or `arcilator` binding. Wait for the new machine before inspecting state. |
| `sample [path]`, `init` | Load an offered Generic IR sample or initialize the selected source. |
| `reset`, `step [N]`, `run`, `pause` | Control execution. Supplying `N` also updates **Step size**. |
| `clock NAME`, `clock none` | Select an available clock or use normal tick behavior. |
| `batch N`, `ui_every N` | Update batch size and UI refresh interval. |
| `watch add NAME`, `watch remove NAME` | Change the watch list. Inspect or empty it with `watch list` or `watch clear`. |
| `bp add NAME VALUE`, `bp remove NAME` | Set an equality breakpoint or remove breakpoints for the given name. Use `bp list` and `bp clear` to inspect and clear the set. |
| `trace start`, `trace stop`, `trace clear`, `trace save` | Control the active recording and download VCD. |
| `memory view [START] [LENGTH]`, `memory write ADDR VALUE` | Refresh the memory window or write a byte. |
| `memory followpc on` | Track the PC. Also accepts `off` and `toggle`. |
| `memory reset [VECTOR]`, `memory karateka` | Apply the Apple II reset vector or load its bundled dump. |
| `memory load_selected`, `memory load_last`, `memory save_dump`, `memory save_snapshot` | Invoke the corresponding media controls where available. |
| `io hires on`, `io color on`, `io sound on` | Change Apple II display or audio settings. Also accepts `off` and `toggle`. |
| `key A`, `key enter`, `key backspace` | Queue one Apple II character or special key. Game Boy accepts button names, for example `key right`. |
| `terminal uart on` | Send keyboard input to a UART guest. `Ctrl+U` exits passthrough. Other actions are `off`, `toggle` and `status`. |
| `tab NAME` | Select `system`, `hierarchy`, `schematic`, `memory`, `waveforms` or `editor`. Aliases include `io`, `components` and `vcd`. |
| `config show`, `terminal show` | Open the sidebar or command drawer. Both accept `hide` and `toggle`. `terminal clear` clears the output. |
| `theme shenzhen`, `theme original` | Select Dark or Light respectively. The browser stores the theme and desktop sidebar preference locally. |
| `set ID VALUE`, `click ID` | Update a named UI input or trigger a control by element ID. IDs can change between builds. |
| `mirb`, `mirb CODE`, `irb CODE` | Start an interactive Ruby session or evaluate a one-shot expression. Type `exit` to leave the interactive session. |

For the Apple II transaction above, start with a fresh board and enter `watch add cpu_addr`, `watch add cpu_we` and `bp add pc_debug 0xB7EF`. Enter `trace start`, then `run`. Wait for the pause at cycle 65. Use `step 1` and `trace save` to retain the transition.

## Machine programs and source maps

**Editor → Program** builds a flat image in the browser. Choose **Build .bin** or press Ctrl/⌘+Enter. The built-in assemblers accept a single file and up to 65,536 bytes of output, subject to each machine's memory limits. They cover a subset of the target instruction sets. Includes, macros and an external linker are unavailable. Select the filenames to download the source, binary and JSON line map. See the [assembly syntax](https://github.com/circtio/circt-web/blob/main/app/components/editor/assembler/README.md) and the [Apple II walkthrough](../simulation/browser-simulation.md#follow-a-program-and-stop-at-a-line).

| Machine | Example entry | Output |
| --- | --- | --- |
| CPU8 | `$0020` | Text page |
| MOS 6502 and Apple II | `$0800` | Text page at `$0400` |
| Game Boy | `$0150` | Cartridge program and LCD |
| RV32, Linux and five-stage pipeline | `0x80000000` | UART at `0x10000000` |
| SPARC64 W1 | `0x10000` | Both cores write to the shared framebuffer |
| AO486 system and CPU | `2000:0100` | VGA text at `B800:0000` |

**Load into memory** starts a fresh, paused machine with the assembled bytes. These are bare-metal programs. The RISC-V images replace the guest OS and the 486 uses a separate real-mode startup without DOS services. The stock demo media stay unchanged.

Each map row records a one-based line, zero-based byte offset, physical address, size and kind. For example, the first 486 instruction is at physical address `0x20100`. A line can emit multiple instructions. Click a line number or use **F9** to stop on an instruction. Data, labels and padding alone cannot trigger a stop. The worker checks instruction addresses within a batch and pauses the whole machine even when another tab is visible. A stop on either W1 core pauses both. Resume with **Run**. Editing disconnects the old mapping until the source and loaded bytes match again.

**Next instruction** or **F10** in the source advances to the next mapped instruction on any core. It pauses after 8,192 clocks if no instruction is reached. A loop or a pseudo-instruction can land on the same line again. The main **Step** button still advances the clock.

**Memory → Source** pairs live bytes with the source that emitted them. Changed bytes are marked. With the stock xv6 image the same control displays the available C source.

**Follow source** scrolls the program to the sampled instruction. This is independent of **Memory → Follow PC**. Program stops and signal breakpoints can both be armed. VCD recording is optional.

## Editor and Ruby runtime

**Editor → Ruby workspace** combines Vim, a terminal and the board's **VCD trace**. **Execute in mirb** reads the current buffer, including unsaved UTF-8 edits. A subsequent execution reads it again. An export failure appears in the editor terminal. The terminal drawer has its own command session. Hiding a terminal releases its canvas and animation loop. The output and prompt return when it reopens.

The [half-adder regression](https://circt.io/simulator/?example=half-adder) executes edited Ruby in a fresh worker per test run. Its result waveform belongs to those test vectors. The global clock controls continue to target the board. See [the editor test sequence](../simulation/browser-simulation.md#run-a-ruby-regression-in-the-editor).

The optional interactive interpreter uses shared memory and requires a secure, cross-origin-isolated page. The hosted app uses a service worker to obtain isolation. A custom host can supply the [isolation headers](../tools/desktop.md#diagnose-a-mismatch). Simulation workers use private memory and can operate without these headers.

## Game Boy runner

The [handwritten board](https://github.com/circtio/circt-rb-examples/blob/main/gems/circt-gameboy/lib/circt/examples/gameboy/hdl/gameboy.rb) runs in DMG mode. The browser supplies a 256-byte boot ROM and a cartridge. Its LCD is 160 × 144 pixels with four shades. This panel has no audio output. For the processor, memory, display and sound hardware see [the Game Boy architecture](./game-boy.md).

### Start and reset behavior

**Start from** selects a cold boot or a validated state from the bundled cartridge. The Interpreter starts at **DMG boot**. Verilator, Compiler and Arcilator have separate checkpoint files and normally start at **New game menu**. The [scene checks](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/checkpoints.ts) compare the PC, frame, scanline, LCD contents and control inputs before accepting the restored state.

| Starting point | Dot in the original boot | Hardware frame | `debug_pc` |
| --- | ---: | ---: | --- |
| Title | 31,911,640 | 439 | `0x0214` |
| New game menu | 39,425,600 | 546 | `0x1167` |
| Level 1 | 57,332,728 | 801 | `0x108A` |

**Pause** and **Resume** retain the accepted state. **Restart** restores the selected starting point and runs. The header **Reset** restores it and pauses. A backend change reloads the bundled cartridge. A single **Step** advances one DMG dot. A step of 70,224 dots spans one normal display period and may cross vertical blank.

### Inputs and media

Focus the LCD for keyboard input. The on-screen controls support mouse and simultaneous touch. The `joystick` pin is active low and reads `0xFF` with every button released. Right alone produces `0xFE` and Start alone produces `0x7F`.

| Button | Keys | Bit cleared |
| --- | --- | --- |
| Right, Left, Up, Down | Arrow keys | 0, 1, 2, 3 respectively |
| A | Z or A | 4 |
| B | X or S | 5 |
| Select | Shift or Backspace | 6 |
| Start | Enter | 7 |

During continuous playback the [input controller](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/controls.ts) stretches brief taps for two frame periods plus one scanline so the guest can poll them. The timer advances only on clocks that received that level. To inspect a particular state, [break on the next sampled input](../simulation/browser-simulation.md#stop-the-game-boy-after-one-dot).

**Open .gb** accepts a local, complete DMG-compatible ROM-only or MBC1 image, header types `0x00` through `0x03`, up to 2 MiB. The file must contain all declared banks. Color-only images, other mappers and persistent cartridge saves are unsupported. **Prince of Persia** restores the bundled cartridge. **Memory** can inspect the selected cartridge banks and access video, work and high RAM. The Apple II snapshot and vector controls are disabled for this runner.

### Playback and debugging

**Scheduled Verilator** uses clock enables and CPU decode state to select hardware work for each dot. Events such as DMA or I/O writes can require a complete transition. The regular model settles at batch boundaries for inspection. Turning scheduling off preserves the board and runs ordinary evaluation on each edge. Reset and single-dot stepping use ordinary evaluation in both modes.

The [playback worker](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/clock.ts) publishes complete machine states and LCD data in order. The page presents at most one new hardware frame per animation callback. Scheduled playback can queue up to three frame periods, about 50 ms at full speed. The queue adds input latency. A faster monitor cannot advance the hardware past the DMG clock. Hiding the browser tab suspends playback.

Pausing discards unpublished work. The [debugger](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/debugger.ts) resumes from the last accepted state and checks breakpoints after each dot. Memory edits, resets and cartridge changes invalidate queued work. A copy of the latest completed board allows the debugger and display to inspect the same state. See [presentation timing](./performance.md#game-boy-presentation-timing) to separate simulation throughput from repaint latency.

## Runtime architecture

The [application entry point](https://github.com/circtio/circt-web/blob/main/app/main.ts) initializes the browser environment. [Bootstrap](https://github.com/circtio/circt-web/blob/main/app/core/bootstrap.ts) connects controls, runtime services and application state. The page handles input and presentation. Three independent worker roles keep hardware state, graph layout and drawing separate.

| Role | State and transfer boundary |
| --- | --- |
| [Simulation worker](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/simulation_worker.ts) | Receives a compiled WebAssembly module and instantiates private memory. For resident boards it owns the circuit, RAM, media and recording. An [ordered channel](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/worker_channel.ts) matches each command to a response from the same session. |
| [Page client](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/worker_simulator.ts) | Holds the latest accepted signal values. The active panel requests its own display or memory window. Changed UART output can arrive independently. Switching panels stops unnecessary reads. |
| Layout worker | The first diagram loads the ELK layout engine. It places symbols and pins and routes connections. A diagram change cancels pending layout. Viewport and activity changes reuse the current geometry. |
| [Drawing worker](https://github.com/circtio/circt-web/blob/main/app/components/explorer/workers/schematic_render_worker.ts) | Receives a canvas when OffscreenCanvas is supported. Keeps geometry and consumes viewport, palette and activity changes. [The visualizer](https://github.com/circtio/circt-visualizer/blob/main/src/index.ts) shares its render list between WebGL 2 and Canvas 2D. |

A hidden panel can stop rendering while the circuit continues. Reopening **System** requests a fresh screen even while paused. An unchanged paused waveform requires no new draw. **Hierarchy** reads live signal values regardless of tracing. The **Sound** panel estimates mono playback from speaker transitions on supported machines. Game Boy shows left and right pin levels without playing audio. The schematic legend distinguishes high or nonzero values, changes and the selected route.

### Artifact compatibility

A packaged board has runtime metadata and a binary plan under `assets/fixtures/<runner>/ir/`, plus source, hierarchy and schematic data where provided. For Apple II, the metadata is `apple2.json` and the plan is `apple2.rhdp`. The [execution-plan loader](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/execution_plan.ts) checks the RHDP header, version, model ID, size and digest. A browser descriptor expects ABI 1, target `wasm32-unknown-unknown` and profile `hw-comb-seq-1`. The maximum payload is 512 MiB.

The runner's simulator binding also identifies a WebAssembly module under `assets/pkg/`. An unrelated board can expose compatible function names and still contain the wrong circuit. Keep the generated presets, plans, simulator modules, device media and worker scripts together. See [artifact identity](../architecture/artifacts.md) for the corresponding native model contract.

### Troubleshooting startup

- **A packaged runner fails before cycle zero.** Check the event log, selected module, matching plan and guest image paths. A blocked worker can abort startup. Serve `simulation_worker.js` and `gameboy_worker.js` from the same origin as the bundle and allow them under the site's worker policy.
- **The header reports main thread fallback.** An unbound generic model can fall back when worker startup fails. A resident machine that loses its only live state requires a reload. Game Boy can continue from its last published board after a playback failure.
- **The schematic renders slowly or loses its canvas.** Layout and drawing can fall back to the page independently. If a drawing worker loses a transferred canvas, the visible panel can create a replacement without resetting the circuit.
- **The board runs but mirb fails.** Check isolation and the optional interpreter assets. Start from the [local server instructions](../simulation/browser-simulation.md#run-the-simulator-locally) or use a [verified desktop bundle](../tools/desktop.md).
