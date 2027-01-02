# Building and verifying the web simulator

The [web project](https://github.com/circtio/circt-web/blob/main/README.md) loads the [visualizer](https://github.com/circtio/circt-visualizer/blob/main/README.md) through a Bun file dependency. The [desktop project](https://github.com/circtio/circt-desktop/blob/main/README.md) packages the same web output. Run the commands here from the [workspace root](../public/installation/dev-environment.md). The paths `web` and `web/desktop` resolve to `packages/circt-web` and `packages/circt-desktop`. The [web simulator reference](../public/reference/web-simulator.md) covers the running application.

## Isolated UI checks

Use a [workspace snapshot](https://github.com/circtio/circt-workspace/blob/main/packages/circt-workspace/README.md#test-an-isolated-component) to test the committed UI sources with only their local dependencies. Selecting the desktop package includes the browser project and the visualizer. To test uncommitted edits, run the Bun commands directly in the corresponding package directories. Keep `circt-visualizer` beside `circt-web`.

```sh
out=$(mktemp -d)
ruby packages/circt-workspace/verify.rb --snapshot circt-desktop "$out/ui"
(cd "$out/ui/circt-web" && bun install --frozen-lockfile && bun run typecheck && bun run test:short)
(cd "$out/ui/circt-desktop" && bun install --frozen-lockfile && bun run typecheck && bun run test)
```

Generating the hardware fixtures and verifying the complete distribution require a full workspace with working symlinks. In Windows Git Bash enable Developer Mode or grant symlink privileges before checkout. With `core.symlinks=false` Git creates plain files in place of links. A checkout in the Linux filesystem under WSL also works.

```sh
git clone -c core.symlinks=true https://github.com/circtio/circt-workspace.git
cd circt-workspace
git -c core.symlinks=true submodule update --init --recursive -- packages
```

## Build pipeline

Install the [pinned compiler](../public/installation/dev-environment.md#install-the-compiler), Ruby bundle and Bun. The shared build tracks 14 simulator binaries. The RV32 pipeline, W1, both AO486 models and the five processor and accelerator experiments have separate build recipes and content hashes. An ordinary build verifies these binaries without running the Verilator or Emscripten toolchains.

```sh
bundle exec rake web:check
(cd web && bun run verify:bundle)
```

The [web tasks](https://github.com/circtio/circt-workspace/blob/main/Rakefile) run the following stages in order.

| Stage | Inputs and checks |
| --- | --- |
| `web:verify` | Install the frozen Bun dependencies, compile five execution plans and compare input and output hashes with `web/assets/pkg/.web_build_stamp`. [Runtime verification](https://github.com/circtio/circt-web/blob/main/tools/verify_simulators.ts) exercises one interpreter, five board-specific compilers, five Verilator models and Arcilator builds for Apple II, Game Boy and RISC-V. Missing or stale inputs fail this stage. |
| `web:generate` | Write the runner descriptors, `.rhdp` files, hierarchy, source bundles, schematics and startup data under `web/assets/fixtures/`. Regenerate both preset modules and the memory asset index. On its own, this task can trigger a complete simulator rebuild when the stamp is missing or stale. |
| `web:bundle:prod` | Package the application, workers, fixtures and `assets/pkg` under `web/dist`. Use `web:bundle` for a development build. |
| Final `web:check` comparisons | Check the SHA-256 of every bundled simulator against the stamp. Compare the packaged Game Boy boot firmware, cartridge and three checkpoint files byte for byte with the source fixtures. |

The additional [bundle verifier](https://github.com/circtio/circt-web/blob/main/tools/verify_bundle.ts) checks the distribution against the active web checkout, including model identities and startup files. A working source tree can hide a missing packaged worker. Test against `dist` before publishing.

For local development use `bundle exec rake web:start` at `127.0.0.1:8080` by default. Pass `'web:start[9191]'` or set `PORT` and `HOST` to change the address. `web:serve` first invokes `web:generate`. The development server injects live reload in index responses. `WEB_WATCH_INTERVAL` defaults to 0.75 seconds. `WEB_WATCH=0` keeps the initial bundle and disables watching. `SKIP_WEB_BUNDLE=1` serves the existing files unchanged with watching disabled.

## Refreshing binaries

Refresh when simulation logic, compiler inputs or wrapper code changes. Install Rust with the `wasm32-unknown-unknown` target, CIRCT, LLVM, [Verilator 5.048](../public/installation/dev-environment.md#install-verilator-5048) and Emscripten. Activate the Emscripten environment. The scheduled Game Boy build uses `--json-only --flatten` and generated C++ field names. The shared Linux build used Rust 1.101.0, CIRCT `firtool-1.162.0`, Clang 22.0.0git and Emscripten 4.0.12. Put an `llvm-mc` with RISC-V target support and `ld.lld` on PATH for the RV32 pipeline. The tested assembler and linker are from LLVM 19.

```sh
rustup target add wasm32-unknown-unknown
(cd web && bun install --frozen-lockfile)
bundle exec rake web:build
bundle exec ruby web/tools/rv32_pipeline/generate.rb "$PWD"
bundle exec ruby web/tools/compile_widgets.rb
bun web/tools/generate_gameboy_checkpoints.ts verilator
bun web/tools/generate_gameboy_checkpoints.ts arcilator
bun web/tools/generate_gameboy_checkpoints.ts compiler
bundle exec rake hygiene:check web:check
bundle exec ruby web/tools/compile_widgets.rb --check
```

The shared build covers CPU8, MOS 6502, Apple II, Game Boy and single-stage RV32, including both xv6 and Linux presets. Regenerate the separate five-stage RV32 Verilator model with `bundle exec ruby web/tools/rv32_pipeline/generate.rb "$PWD"` from the workspace root. The Game Boy saves contain generated state, so distribute the matching checkpoints with the binary. The [W1](https://github.com/circtio/circt-web#sparc64-and-five-stage-risc-v), [AO486 CPU](https://github.com/circtio/circt-web#ao486-floppy-boot) and [AO486 board](https://github.com/circtio/circt-web/tree/main/tools/ao486/system) builds use separate commands and Emscripten 3.1.69. The W1 and full AO486 builds derive component ports and connections from Verilator JSON and package source archives. Run the bundle verifier after regenerating them. It checks all 14 Verilator modules against `tools/verilator.version` and verifies the shared build stamp.

The [generator](https://github.com/circtio/circt-workspace/blob/main/lib/rhdl/cli/tasks/web_generate_task.rb) hashes the runtime and build sources, five plans and five auxiliary HDL hierarchies. It also includes the native CIRCT host sources and headers that transform Arcilator inputs. It checks the inputs again after compilation before refreshing the stamp. If a hash changed during the build, hold the source revision fixed and rebuild.

- After a Game Boy change, regenerate [the checkpoint files](#game-boy-checkpoints) before running `web:check`.
- Rerun `web:check` to regenerate the presets. Confirm the recorded output hashes and repeat the build with the same tools to check reproducibility. Compare a saved copy of the stamp with the regenerated file. The builders remap local paths, and runtime verification scans the binaries for embedded local filenames.
- Review the changes in `packages/circt-web`. Include `assets/pkg/.web_build_stamp`, changed simulator binaries, changed checkpoint files and both generated preset modules. Include input changes in their owning repositories and update the workspace pins together. A single-backend benchmark build cannot certify the full stamp.

For the optional browser Ruby runtime, run `bundle exec rake web:mruby` with Emscripten activated before bundling. This builds mruby 3.4.0, mirb and the terminal worker. It embeds the gem sources from `packages/circt-rb/gems/*/lib` at installed require paths. Rebuild after changing those libraries. The [terminal regression](https://github.com/circtio/circt-web/blob/main/test/integration/terminal_mirb.test.ts) checks a Ruby register through reset and clock edges.

## Rebuild a fixed hardware experiment

The T1, T2, A2O, BOOM and NVDLA examples have their own Verilator builds.
Their source archives include the exact SystemVerilog, driver and workload
for each WebAssembly module. Follow the
[processor build guide](https://github.com/circtio/circt-web/tree/main/tools/processors)
after changing the hardware, a board or a guest. Run these checks in the workspace.

```sh
bundle exec ruby web/tools/processors/verify.rb --fresh "$PWD" sparc_t1 sparc_t2 a2o boom nvdla
python3 -B -m unittest discover -s web/tools/processors/test
(cd web && bun run typecheck && bun run test:short && bun run build:prod)
(cd web && RHDL_REQUIRE_CHROMIUM=1 RHDL_TEST_DIST_ONLY=1 bun test test/integration/processors.test.ts)
```

Set `CIRCT_WEB_CHIP8_FULL=1` for the long live T1 diagnostic. The normal
smoke test exercises the cold reset, pause, restart and the independent
recording. The full test waits for 32 good traps and checks 129 L2 bytes.
Run `web:check` and `bun run verify:bundle` as above for the complete distribution.

## Adding a runner or backend

1. Add the configuration to `RUNNER_CONFIG_PATHS` in the [generator](https://github.com/circtio/circt-workspace/blob/main/lib/rhdl/cli/tasks/web_generate_task.rb). The current sources are `examples/{8bit,mos6502,apple2,gameboy,riscv}/config.json` and `examples/riscv/config_linux.json`. The Linux and xv6 presets share a hardware model and have different startup assets.
2. In the `runner` object supply a unique `id`, a `label`, the Ruby `topClassName` and a nonempty `requires` list relative to the workspace. For a generated board supply `simIrPath`, `explorerIrPath`, `sourceBundlePath` and `schematicPath` under `./assets/fixtures/`. Give the guest image paths, memory locations, I/O mode and exact binary paths for supported engines. Confirm loaders report missing startup media.
3. The generator sorts by integer `order`, default 1000, then ID. Mark one default. `traceEnabledOnLoad` overrides the older `defaults.traceEnabled`. Both default to false. The [preset module](https://github.com/circtio/circt-web/blob/main/app/components/runner/config/presets.ts) adds Generic IR and controls the direct-link allowlist. Adding a preset does not automatically accept it in `?runner=`.
4. Implement the [simulator ABI](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/wasm_ir_simulator.ts) and board-specific memory and I/O operations. Keep DOM access, audio and display on the page. Send plain data and transferable buffers through the [machine protocol](https://github.com/circtio/circt-web/blob/main/app/components/sim/runtime/machine_protocol.ts). The [worker host](https://github.com/circtio/circt-web/blob/main/app/components/sim/workers/simulation_host.ts) creates a private instance. The [resident machine](https://github.com/circtio/circt-web/blob/main/app/components/sim/workers/machine.ts) handles ordered commands against that instance.
5. Register new binaries in the build, stamp and verification lists. Run `web:build` when the inputs change, then `web:check`. Inspect `app/components/runner/config/generated_presets.ts` and `generated_presets.mjs` in `circt-web`. A second generation should leave both unchanged.
6. Test startup by direct URL and via the selector. Assert the loaded program address, backend identity, reset values, clock behavior, breakpoint stop and one observable I/O transaction. Switch machines with an outstanding worker request. No reply from the previous session may alter the new board.

## Controllers and views

[Bootstrap](https://github.com/circtio/circt-web/blob/main/app/core/bootstrap.ts) joins DOM references, runtime context, application state, event logging and controller wiring. The [registry](https://github.com/circtio/circt-web/blob/main/app/core/controllers/registry.ts) groups shell, runner, explorer, I/O, simulator and watch controls. [Lazy getters](https://github.com/circtio/circt-web/blob/main/app/core/controllers/registry_lazy_getters.ts) construct controllers on first use. [Startup](https://github.com/circtio/circt-web/blob/main/app/core/controllers/startup.ts) handles entry through a preset URL before any interaction.

The shell lives in `web/index.html`. Lit components under `app/components/*/ui/` own panel markup and styles. Bindings forward DOM events to the controllers. The [store bridge](https://github.com/circtio/circt-web/blob/main/app/core/state/store_bridge.ts) exposes `window.__RHDL_REDUX_STORE__`, `window.__RHDL_UX_STATE__` and the manual sync function `window.__RHDL_REDUX_SYNC__` for diagnostics. Inspect the state after a reply from the active worker. A displayed snapshot can lag queued operations.

When changing a view, check both visibility transitions. Hidden panels should stop drawing. Reopening a paused display must refresh the current image. Trace capture can continue across tab changes. Components still need current values with recording off. The [visibility test](https://github.com/circtio/circt-web/blob/main/test/integration/renderer_visibility.test.ts) counts draws, schematic requests and table renders.

For the [schematic](../public/reference/web-simulator-internals.md#parts-of-the-program), cache the layout until the diagram changes. Drawing updates send the viewport, palette and activity bytes for nets, pins and wires. WebGL 2 batches routed wire segments in an instanced pass. Canvas 2D consumes the same render list. Exercise both paths, including a lost or unavailable drawing worker after canvas transfer. A replacement canvas must preserve the simulation and probe selection.

## Game Boy worker

**Max** and **Slow** use the worker that advances to an exact dot, as do runs with breakpoints. **Normal** uses paced LCD playback when there are no stops. The display cadence and tab benchmarks select Normal explicitly. The hardware throughput benchmark exercises Max.

The [clock adapter](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/clock.ts) schedules hardware batches and input levels against a private worker instance. It can queue up to three frames with scheduled whole-frame playback. The foreground board accepts a returned checkpoint and LCD only while that work remains valid. After a debugger edit, reinitialize from the accepted state before resuming. Destroy the transport when replacing the cartridge or changing runners. Late work must leave the foreground and trace unchanged.

The [session](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/session.ts) and [debugger](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/debugger.ts) bridge playback with single-dot inspection. Check both paths after changing the scheduler. Verify the title and menu, joystick samples, reset, banked memory and a local cartridge. Compare scheduled and plain Verilator at the same dot. The [timing protocol](../public/reference/performance.md#measure-the-game-boy-display) distinguishes correct replay, canvas delivery and clock drift.

```sh
(cd web && bun test test/components/gameboy/)
(cd web && RHDL_REQUIRE_CHROMIUM=1 RHDL_TEST_DIST_ONLY=1 bun test test/integration/gameboy_runner.test.ts)
```

## Game Boy checkpoints

The [checkpoint generator](https://github.com/circtio/circt-web/blob/main/tools/generate_gameboy_checkpoints.ts) executes one cold replay from firmware for each compiled engine. It uses the matching `gameboy.json` and `gameboy.rhdp` with the workspace boot and cartridge images. Keep those inputs fixed. Only run the overwrite commands below when updating the corresponding tracked fixture.

```sh
bun web/tools/generate_gameboy_checkpoints.ts verilator
bun web/tools/generate_gameboy_checkpoints.ts compiler
bun web/tools/generate_gameboy_checkpoints.ts arcilator
bundle exec rake web:check
```

The outputs in `web/assets/fixtures/gameboy/roms/` are `pop.verilator.checkpoints`, `pop.checkpoints` and `pop.arcilator.checkpoints` respectively. To audit an existing bundle, supply a second argument with a temporary path.

```sh
out=$(mktemp -d)
bun web/tools/generate_gameboy_checkpoints.ts verilator "$out/pop.verilator.checkpoints"
cmp web/assets/fixtures/gameboy/roms/pop.verilator.checkpoints "$out/pop.verilator.checkpoints"
```

The [bundle format](https://github.com/circtio/circt-web/blob/main/app/components/gameboy/lib/checkpoints.ts) starts with `RHDLGB02` and three SHA-256 hashes over the UTF-8 descriptor, firmware and cartridge. Three equal-sized engine states follow in title, menu and level order. A final SHA-256 covers all preceding bytes. State space 11 transfers one complete state of at most 256 KiB. The [runtime format](https://github.com/circtio/circt-runtime/blob/main/ir/common/gameboy_core_checkpoint.rs) records signal words, memory, previous clock levels, the bus and LCD. The interpreter has a different layout and supports live state transfer without a packaged checkpoint.

Use the [scene table](../public/reference/web-simulator-game-boy.md) for the exact dot, PC and frame. Every saved scene also requires scanline 148, `joystick=0xff`, `speedup=1`, `reset=0` and its expected LCD hash. The generator restores into a second simulator, advances both by 1,024 dots and compares the complete state digests. A matching screenshot alone cannot establish continuation.

## Browser tests

The [test levels](https://github.com/circtio/circt-web/blob/main/test/scripts/test_levels.ts) require different assets. Start with the narrowest relevant file under `web/test/core`, `web/test/components` or `web/test/integration`. Run `(cd web && bunx playwright install chromium --only-shell)` after installing the web dependencies.

| Command in `web` | Coverage |
| --- | --- |
| `bun run test:short` or `bun run test` | Unit tests for state, clocks, protocols, bindings and widgets. No production build required. |
| `bun run test:med` | Unit and Chromium tests, excluding both long xv6 boots and unavailable optional suites. Requires `dist/index.html`. Only the terminal Ruby test requires the mruby assets. |
| `bun run test:full` | Requires mruby and xv6 inputs in both source and production assets. Includes both shell boots. Serves production files only. |
| `bun run test:integration` | Browser scenarios alone. Missing dependencies can cause skips. Dedicated widget tests have their own switches below. |

```sh
(cd web && bun run typecheck && bun test test/core/state/store.test.ts)
bundle exec rake web:check
(cd web && RHDL_TEST_DIST_ONLY=1 bun run test:med)
```

For full coverage, activate Emscripten and run `bundle exec rake web:mruby web:check` followed by `(cd web && bun run test:full)`. The browser harness sends the required isolation headers. For production smoke tests, require a browser and restrict the harness to packaged files.

```sh
(
  cd web || exit 1
  RHDL_REQUIRE_CHROMIUM=1 RHDL_TEST_DIST_ONLY=1 bun test \
    test/integration/app_load.test.ts \
    test/integration/simulation_worker.test.ts \
    test/integration/gameboy_runner.test.ts \
    test/integration/schematic_probe.test.ts \
    test/integration/schematic_webgl_wires.test.ts \
    test/integration/renderer_visibility.test.ts
)
```

The [worker test](https://github.com/circtio/circt-web/blob/main/test/integration/simulation_worker.test.ts) instruments WebAssembly calls on the page. It verifies the machine, worker ownership and VCD download. Delayed replies during pause, reset and replacement expose ordering errors. Add the CPU8 autoload, MOS 6502 compiler and RISC-V load tests when changing memory preload. For application screenshots, `(cd web && bun run screenshots --main-only)` replays an Apple II breakpoint and step. Set `CIRCT_WORKSPACE_ROOT` to a temporary workspace path for a review copy.

## Embeds and book checkpoints

The [embedding guide](../public/tools/embedding.md) documents the host interface. A book pairs a demo and preset with a Ruby program, input limits, a list of checkpoints and assertions. The [catalog](https://github.com/circtio/circt-web/blob/main/widgets/books/catalog.ts) resolves that pair before selecting a checkpoint. Keep published IDs stable across regenerated images.

1. After generating the full simulator fixtures, run `bundle exec ruby web/tools/compile_widgets.rb --check`. The [compiler](https://github.com/circtio/circt-web/blob/main/tools/compile_widgets.rb) compares the small compiled circuits and board models, generates probe and schematic manifests, and runs each book's `program.rb --image` in a separate process to check all six `image.json` files. Run it without `--check` only to regenerate those tracked outputs.
2. Review [probe definitions](https://github.com/circtio/circt-web/blob/main/tools/widget_probes.rb) for widths, pin labels and Ruby source locations. [Route generation](https://github.com/circtio/circt-web/blob/main/tools/widget_schematics.rb) binds probe IDs to hardware nets and checks endpoints. Confirm that a schematic selection and its waveform refer to the same sample.
3. Run `(cd web && bun test test/components/widgets/programs.test.ts test/components/widgets/checks.test.ts)` to visit the chapter boundaries, change inputs and verify deterministic replay. Use `(cd web && bun widgets/books/cpu8/test.ts --frame)` to check the full 80 × 24 display program.
4. Run `(cd web && bun run build:widgets && bun run test:widgets:standalone)` to check a standalone distribution without cartridge assets. Build and test the media-enabled version separately, using only assets you can run and distribute.

```sh
(
  cd packages/circt-web || exit 1
  bun run build:widgets --roms ../../examples/gameboy/software/roms
  bun run test:widgets
)
```

The embed output lives under `dist/embed/v1/`. Rebuild it after bundling the full application. Keep the loader, catalog, model data, workers, styling and versioned assets together.

## Packaging and publishing

- For the [desktop app](../public/tools/desktop.md), build the Ruby terminal and run `(cd web && bun run verify:bundle --desktop)`. The desktop prebuild checks the terminal, simulation and schematic workers, boot files, checkpoints and model identities before copying the verified bundle.
- The [circt.io workflow](https://github.com/circtio/circt-io/blob/main/.github/workflows/deploy.yml) reads the workspace commit in `site/workspace.rev`. It builds the Ruby terminal, verifies the web bundle and widget models, builds the embeds and runs production browser tests. Publish the changed packages first, update the workspace pins together, then update the website pin. Verify both `/simulator/` and `/embed/v1/` after deployment.
- The optional [standalone Pages workflow](https://github.com/circtio/circt-workspace/blob/main/.github/workflows/pages.yml) is manually dispatched in the workspace repository. It runs `web:check`, checks widget models, verifies the bundle and builds the media-enabled embeds. It copies `dist/` and adds `.nojekyll`. This job omits the optional Ruby terminal build.

The simulation workers use private WebAssembly memory. The optional mirb terminal needs cross-origin isolation for shared memory. Serve `Cross-Origin-Opener-Policy: same-origin`, `Cross-Origin-Embedder-Policy: require-corp` and `Cross-Origin-Resource-Policy: same-origin` on a custom host. On supported secure top-level hosts, including GitHub Pages and circt.io, the [entry point](https://github.com/circtio/circt-web/blob/main/app/main.ts) tries to install `coi-serviceworker.js` before starting the simulator. A ready worker can trigger a reload. Failed registration leaves ordinary board simulation available.
